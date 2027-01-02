-- Database tests for drawing the link pictures with an empty box again (S1-E5-56).
-- What it proves:
-- - a card's words with a sign the fonts lack are found, ordinary words in ten languages are not;
-- - the job waits for its first half hour, while another card is due and while books are being loaded;
-- - it makes only the cards with such a sign due, never one without a picture, and the old picture stays;
-- - it works in groups and removes itself after the last card;
-- - members and visitors can't call it.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
-- Test data: a classic author with three works, inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

/* ---------- 1. Which words hold such a sign ---------- */

select is(public.link_card_has_rare_signs(jsonb_build_object('opening', words)), expected, description)
from (values
  (E'1801.\u2060—I have just returned', true, 'an invisible joiner before a dash is found'),
  (E'a well\u2011known man', true, 'and a hyphen that doesn''t break'),
  (E'Mr. \u2E3A of \u2E3A', true, 'and a double dash'),
  ('Țară, Ærø, l’été, Straße, ¿Qué?, Ελλάδα, Москва „Da“ – «no» — … “yes” €', false, 'words in our languages are not'),
  ('羅生門', false, 'nor is a book in Japanese, which has no picture of its own'),
  (null, false, 'nor is a card without words')
) as texts (words, expected, description);

/* ---------- 2. The test cards ---------- */

-- Every card that is there counts as drawn, and no seeded book counts as just added.
create function pg_temp.settle_cards() returns void language sql as $$
  update public.link_cards set stale = false, claimed_at = null, file_path = gen_random_uuid() || '.png',
    alt_text = 'A card', drawn_version = public.link_card_fingerprint(public.link_card_details(subject_kind, subject_id));
$$;
-- The job's place at its beginning.
create function pg_temp.start_again() returns void language sql as $$
  update public.settings set value = jsonb_build_object('starts_at', now() - interval '1 minute', 'looked', 0,
    'marked', 0, 'is_done', false) where key = 'link_card_rare_signs_walk';
$$;
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000743', 'Test Author', 1848);
create temporary table works (slug text primary key, title text, body text);
insert into works values
  ('t743-heights', 'Heights', E'1801.\u2060—I have just returned from a visit to my landlord.'),
  ('t743-plain', 'Plain', 'It was a cold day—and a long one.'),
  ('t743-no-picture', 'Nothing', E'A well\u2011known man.');
insert into public.stories (user_id, title, slug, category_id, language_code, rating, visibility, first_published_at, classic_author_id)
select '00000000-0000-4000-8000-000000000001', title, slug,
  (select categories.id from public.categories order by categories.slug limit 1), 'en', 'all_ages', 'public', now(),
  '00000000-0000-4000-9400-000000000743'
from works;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c743000' || row_number() over (order by slug), 1, 'One', works.body, 3, 'published', 'One', works.body, 3, now()
from public.stories join works using (slug);
insert into public.link_cards (subject_kind, subject_id)
select 'story', stories.id from public.stories join works using (slug)
on conflict do nothing;
update public.classic_works set created_at = now() - interval '1 day';
select pg_temp.settle_cards();
update public.link_cards set file_path = null, alt_text = null
where subject_id = (select id from public.stories where slug = 't743-no-picture');

create function pg_temp.due_stories() returns text language sql as $$
  select coalesce(string_agg(stories.slug, ' ' order by stories.slug), 'none')
  from public.link_cards join public.stories on stories.id = link_cards.subject_id
  where link_cards.stale;
$$;

/* ---------- 3. When it waits ---------- */

select is(public.mark_link_cards_with_rare_signs(), 0, 'it waits half an hour, until the new drawing is out');
select pg_temp.start_again();
update public.link_cards set stale = true where subject_kind = 'site';
select is(public.mark_link_cards_with_rare_signs(), 0, 'it waits while another card is due');
update public.link_cards set stale = false where subject_kind = 'site';
insert into public.classic_works (story_id, kind, original_language, source_title, source_url, added_by_user_id)
select id, 'novel', 'en', 'A source edition', 'https://example.org/source', '00000000-0000-4000-8000-000000000008'
from public.stories where slug = 't743-plain';
update public.link_cards set stale = false;
select is(public.mark_link_cards_with_rare_signs(), 0, 'and while books are being loaded');
select is(public.setting_value('link_card_rare_signs_walk') ->> 'looked', '0', 'without looking at any card');
update public.classic_works set created_at = now() - interval '1 day';
update public.link_cards set stale = false;

/* ---------- 4. What it marks ---------- */

select public.mark_link_cards_with_rare_signs(1);
select is(public.setting_value('link_card_rare_signs_walk') ->> 'looked', '1', 'a group of one looks at one card');
select pg_temp.start_again();
update public.link_cards set stale = false;
-- The test data holds more than two hundred cards, so this group is large enough for all of them. About us
-- shows two books on its picture in each of the ten languages, so those hold the sign too (S1-E18-65).
select is(public.mark_link_cards_with_rare_signs(10000), 11,
  'it makes eleven cards due: the book and the ten pictures of About us that show it');
select is(pg_temp.due_stories(), 't743-heights',
  'the book with the sign, not one without it and not one that has no picture');
select is((select count(*)::integer from public.link_cards where stale and file_path is null), 0,
  'the old picture stays until the new one is ready');

/* ---------- 5. The end ---------- */

update public.link_cards set stale = false;
select public.mark_link_cards_with_rare_signs();
select is((public.setting_value('link_card_rare_signs_walk') ->> 'is_done'), 'true', 'after the last card it is done');
select is((select count(*)::integer from cron.job where jobname = 'mark-link-cards-with-rare-signs'), 0,
  'and removes itself from the schedule');

/* ---------- 6. Who may call it ---------- */

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.mark_link_cards_with_rare_signs()', '42501', null, 'a member can''t call it');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok('select public.mark_link_cards_with_rare_signs()', '42501', null, 'nor can a visitor');

select * from finish();
rollback;
