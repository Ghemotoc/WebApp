-- Database tests for drawing the link pictures again in the colors of their cover (S1-E18-60).
-- What it proves:
-- - the job waits for its first half hour, while another card is due and while books are being loaded;
-- - it takes stories, chapters and threads that have a picture, and no other kind;
-- - a picture drawn after the job began is left alone, and the old picture stays until the new one is ready;
-- - it works in groups and removes itself after the last card;
-- - members and visitors can't call it.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
-- Test data: the cards of the seeded stories; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The test cards ---------- */

-- Five cards with a picture, one of each kind that matters, and one story without a picture.
delete from public.link_cards;
update public.classic_works set created_at = now() - interval '1 day';
insert into public.link_cards (subject_kind, subject_id, file_path, alt_text, drawn_version, drawn_at, stale)
select kind, gen_random_uuid(), gen_random_uuid() || '.png', 'A card', 'old', now() - interval '1 day', false
from unnest(array['story', 'chapter', 'thread', 'writer', 'help']) as kind;
insert into public.link_cards (subject_kind, subject_id, stale) values ('story', gen_random_uuid(), false);
-- The job's place at its beginning.
create function pg_temp.start_again() returns void language sql as $$
  update public.settings set value = jsonb_build_object('starts_at', now() - interval '1 minute', 'marked', 0,
    'is_done', false) where key = 'link_card_cover_colors_walk';
$$;
create function pg_temp.due_kinds() returns text language sql as $$
  select coalesce(string_agg(subject_kind, ' ' order by subject_kind), 'none') from public.link_cards where stale;
$$;

/* ---------- 2. When it waits ---------- */

select is(public.redraw_link_cards_in_cover_colors(), 0, 'it waits half an hour, until the new drawing is out');
select pg_temp.start_again();
update public.link_cards set stale = true where subject_kind = 'writer';
select is(public.redraw_link_cards_in_cover_colors(), 0, 'it waits while another card is due');
update public.link_cards set stale = false;
insert into public.classic_works (story_id, kind, original_language, source_title, source_url, added_by_user_id)
select id, 'novel', 'en', 'A source edition', 'https://example.org/source', '00000000-0000-4000-8000-000000000008'
from public.stories where classic_author_id is null order by created_at, id limit 1;
update public.link_cards set stale = false;
select is(public.redraw_link_cards_in_cover_colors(), 0, 'and while books are being loaded');
select is(pg_temp.due_kinds(), 'none', 'without asking for any picture');
update public.classic_works set created_at = now() - interval '1 day';

/* ---------- 3. What it asks for ---------- */

select is(public.redraw_link_cards_in_cover_colors(1), 1, 'a group of one asks for one picture');
select is(public.redraw_link_cards_in_cover_colors(1), 0, 'the next group waits until that one is drawn');
select pg_temp.start_again();
update public.link_cards set stale = false;
select public.redraw_link_cards_in_cover_colors();
select is(pg_temp.due_kinds(), 'chapter story thread',
  'it asks for the pictures of stories, chapters and threads, and never for a card without a picture');
select is((select count(*)::integer from public.link_cards where stale and (file_path is null or drawn_version is not null)), 0,
  'the old picture stays until the new one is ready');
select pg_temp.start_again();
update public.link_cards set stale = false, drawn_at = now() where subject_kind = 'chapter';
update public.link_cards set stale = false;
select public.redraw_link_cards_in_cover_colors();
select is(pg_temp.due_kinds(), 'story thread', 'a picture drawn after the job began has the new look already');

/* ---------- 4. The end ---------- */

update public.link_cards set stale = false;
select public.redraw_link_cards_in_cover_colors();
select is((public.setting_value('link_card_cover_colors_walk') ->> 'is_done'), 'true', 'after the last card it is done');
select is((select count(*)::integer from cron.job where jobname = 'redraw-link-cards-in-cover-colors'), 0,
  'and removes itself from the schedule');

/* ---------- 5. Who may call it ---------- */

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.redraw_link_cards_in_cover_colors()', '42501', null, 'a member can''t call it');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok('select public.redraw_link_cards_in_cover_colors()', '42501', null, 'nor can a visitor');

select * from finish();
rollback;
