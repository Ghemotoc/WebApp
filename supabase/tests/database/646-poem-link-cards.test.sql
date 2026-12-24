-- Database tests for drawing the link pictures of classic poems again (S1-E5-21; Robert, 23 Dec 2026).
-- What it proves:
-- - only a card that quotes verse gets another fingerprint; prose and cards without a quote keep theirs;
-- - the job marks a live poem and a play in verse, never prose, an 18+ poem (it quotes nothing), a member's
--   poem or a poem that is hidden, and the old picture stays until the new one is drawn;
-- - it works in groups, waits while another card is due or a book was added in the last half hour, and
--   removes itself after the last card;
-- - a card that was drawn from the new fingerprint is not marked again;
-- - members and visitors can't call it.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
-- Test data: a classic author with six works and one member's poem, inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

/* ---------- 1. The fingerprint ---------- */

create function pg_temp.old_fingerprint(details jsonb) returns text language sql as $$
  select md5(public.link_card_drawing_version() || ':' || details::text);
$$;
select is(public.link_card_fingerprint(details), pg_temp.old_fingerprint(details), description)
from (values
  ('{"kind": "classic", "opening": "It was cold.\nIt was dark.\n\nHe went out."}'::jsonb, 'prose keeps its fingerprint'),
  ('{"kind": "classic", "opening": null}'::jsonb, 'so does a card without a quote'),
  ('{"kind": "story", "blurb": "One  \nTwo"}'::jsonb, 'and a card whose blurb has a set line break')
) as cards (details, description);
select isnt(public.link_card_fingerprint(details), pg_temp.old_fingerprint(details), description)
from (values
  (jsonb_build_object('opening', E'I  \nIn plenty and in time of need  \nWhen'), 'a poem''s card changes'),
  (jsonb_build_object('opening', E'If music be the food of love,\\\nplay on'), 'also when a backslash marks the break')
) as cards (details, description);

/* ---------- 2. The test cards ---------- */

-- Every card that is there counts as drawn, and no seeded book counts as just added.
create function pg_temp.settle_cards() returns void language sql as $$
  update public.link_cards set stale = false, claimed_at = null, file_path = gen_random_uuid() || '.png',
    alt_text = 'A card', drawn_version = pg_temp.old_fingerprint(public.link_card_details(subject_kind, subject_id));
$$;
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000646', 'Test Poet', 1889);
create temporary table works (slug text primary key, body text, rating public.story_rating);
insert into works values
  ('t646-poem', E'I  \nIn plenty and in time of need  \nWhen', 'all_ages'),
  ('t646-play', E'If music be the food of love,\\\nplay on', '13_plus'),
  ('t646-prose', E'It was cold.\nIt was dark.', 'all_ages'),
  ('t646-adult', E'One line  \nand another', '18_plus'),
  ('t646-hidden', E'One line  \nand another', 'all_ages'),
  ('t646-member', E'One line  \nand another', 'all_ages');
insert into public.stories (user_id, title, slug, category_id, language_code, rating, visibility, first_published_at, classic_author_id)
select '00000000-0000-4000-8000-000000000001', slug, slug,
  (select categories.id from public.categories order by categories.slug limit 1), 'en', rating,
  case slug when 't646-hidden' then 'private' else 'public' end::public.story_visibility, now(),
  case when slug <> 't646-member' then '00000000-0000-4000-9400-000000000646'::uuid end
from works;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c646000' || row_number() over (order by slug), 1, 'One', works.body, 3, 'published', 'One', works.body, 3, now()
from public.stories join works using (slug);
insert into public.link_cards (subject_kind, subject_id)
select 'story', stories.id from public.stories join works using (slug)
on conflict do nothing;
update public.classic_works set created_at = now() - interval '1 day';
select pg_temp.settle_cards();

create function pg_temp.due_stories() returns text language sql as $$
  select coalesce(string_agg(stories.slug, ' ' order by stories.slug), 'none')
  from public.link_cards join public.stories on stories.id = link_cards.subject_id
  where link_cards.stale;
$$;

/* ---------- 3. When it waits ---------- */

update public.link_cards set stale = true where subject_kind = 'site';
select is(public.mark_poem_link_cards(), 0, 'it waits while another card is due');
select pg_temp.settle_cards();
insert into public.classic_works (story_id, kind, original_language, source_title, source_url, added_by_user_id)
select id, 'poem', 'en', 'A source edition', 'https://example.org/source', '00000000-0000-4000-8000-000000000008'
from public.stories where slug = 't646-poem';
select pg_temp.settle_cards();
select is(public.mark_poem_link_cards(), 0, 'and while books are being loaded');
select is(public.setting_value('poem_link_cards_walk') ->> 'looked', '0', 'without looking at any card');
update public.classic_works set created_at = now() - interval '1 day';
select pg_temp.settle_cards();

/* ---------- 4. What it marks ---------- */

select public.mark_poem_link_cards(1);
select is(public.setting_value('poem_link_cards_walk') ->> 'looked', '1',
  'a group of one looks at one card');
update public.settings set value = '{"looked": 0, "marked": 0, "is_done": false}' where key = 'poem_link_cards_walk';
select pg_temp.settle_cards();
select is(public.mark_poem_link_cards(), 2, 'it marks two of the cards');
select is(pg_temp.due_stories(), 't646-play t646-poem',
  'the poem and the play in verse, not prose, an 18+ poem, a hidden one or a member''s');
select is((select count(*)::integer from public.link_cards where stale and file_path is null), 0,
  'the old pictures stay until the new ones are ready');
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'due'), 2, 'the worker draws both');

/* ---------- 5. The end ---------- */

update public.link_cards set stale = false, claimed_at = null,
  drawn_version = public.link_card_fingerprint(public.link_card_details(subject_kind, subject_id))
where stale;
select public.mark_poem_link_cards();
select is((public.setting_value('poem_link_cards_walk') - 'after' - 'looked'), '{"marked": 2, "is_done": true}'::jsonb,
  'after the last card it says how many it marked');
select is((select count(*)::integer from cron.job where jobname = 'mark-poem-link-cards'), 0,
  'and removes itself from the schedule');
update public.settings set value = '{"looked": 0, "marked": 0, "is_done": false}' where key = 'poem_link_cards_walk';
select is(public.mark_poem_link_cards(), 0, 'a card drawn since then is not marked again');

/* ---------- 6. Who may call it ---------- */

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.mark_poem_link_cards()', '42501', null, 'a member can''t call it');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok('select public.mark_poem_link_cards()', '42501', null, 'nor can a visitor');

select * from finish();
rollback;
