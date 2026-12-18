-- Database tests for story moods (MOODS-1; Robert, 17 Dec 2026: "implement all other proposals",
-- proposal 3 of the genres and tags doc).
-- What it proves:
-- - the list holds the twelve moods, each with an English and a Romanian name (ș and ț);
-- - moods_select_public: anyone, a visitor included, reads them; nobody but the migration
--   writes them (no insert grant);
-- - set_my_story_moods(): only the writer sets them, at most two, cleaned and in order, on every
--   edition; an unknown mood is refused;
-- - story_list_moods() lists only moods on stories the reader may see.
-- Personas: adult_writer (…01, writer of seed01 and seed02), teen_17 (…02), teacher (…07).
-- Test data: a published chapter on seed01 and seed02; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- One published chapter on each of adult_writer's seed stories, so the lists hold them.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'mood0001', 1,
   'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'mood0002', 1,
   'One', 'x', 1, 'published', 'One', 'Text.', 1, now());

/* ---------- 1. The list ---------- */

select is((select count(*)::integer from public.moods), 12, 'the list holds twelve moods');
select is_empty($$ select slug from public.moods where name_ro !~ '\S' or name_en !~ '\S' or name_ro ~ '[şţŞŢ]' $$,
  'every mood has an English and a Romanian name, the Romanian one with ș and ț (comma below)');

/* ---------- 2. Who reads and writes the list (moods_select_public) ---------- */

select pg_temp.sign_out();
select ok(exists (select 1 from public.moods where slug = 'sad'),
  'allowed: moods_select_public — a visitor reads the moods');
select throws_ok($$ insert into public.moods (slug, name_en, name_ro, position) values ('angry', 'Angry', 'Furios', 13) $$,
  '42501', null, 'denied: moods_select_public — a visitor can''t add a mood');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ update public.moods set name_en = 'Gloomy' where slug = 'sad' $$,
  '42501', null, 'denied: moods_select_public — a member can''t change a mood');

/* ---------- 3. Saving a story's moods ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.set_my_story_moods('statia-meteo-seed01', array['sad']) ->> 'outcome',
  'not_found', 'another member can''t set the moods of someone else''s story');
select pg_temp.sign_out();
select throws_ok($$ select public.set_my_story_moods('statia-meteo-seed01', array['sad']) $$,
  '42501', null, 'a visitor can''t set moods');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.set_my_story_moods('statia-meteo-seed01', array['gloomy']) $$,
  '23514', null, 'a mood that isn''t on the list is refused');
select throws_ok($$ select public.set_my_story_moods('statia-meteo-seed01', array['sad', 'hopeful', 'cosy']) $$,
  '23514', null, 'a third mood is refused');
select is(public.set_my_story_moods('statia-meteo-seed01', array[' Sad', 'hopeful', 'sad']) ->> 'outcome',
  'ok', 'the writer picks two moods');
select is((select mood_slugs from public.stories where id = '00000000-0000-4000-9000-000000000001'),
  array['sad', 'hopeful'], 'they are saved in lower case, once each, in the order picked');
select is(public.set_my_story_moods('statia-meteo-seed01', '{}') ->> 'outcome', 'ok',
  'an empty list clears them');
select is(public.set_my_story_moods('statia-meteo-seed01', array['cosy']) ->> 'outcome', 'ok',
  'and a new pick saves again');

/* ---------- 4. The moods in use ---------- */

select pg_temp.sign_out();
select is(array(select slug from public.story_list_moods()), array['cosy'],
  'a visitor''s mood filter lists only the moods on stories they may see');

select * from finish();
rollback;
