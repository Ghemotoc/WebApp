-- Database tests for the counts beside the Story Atlas sections (NEWLOOK-8a; boards E21 to E34;
-- CLAUDE.md rules 1 and 15).
-- What it proves:
-- - atlas_section_counts() counts the writer's own story: characters, relationships, world
--   entries, live chapters, open ideas (a done one leaves the count) and the areas readers see;
-- - another member gets not_found for a story that isn't theirs, and a visitor can't call it;
-- - the answer carries numbers only, never the user ID.
-- No new table or policy: the function reads through the same book_* helpers as the pages.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's (…01) seed story gets a plan with two areas on, two characters and one
-- relationship between them, two chapters (one deleted), and three ideas (one done).
insert into public.story_plans (story_id, user_id, public_areas)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
  array['characters', 'relationship_map'])
on conflict (story_id) do update set public_areas = excluded.public_areas;
insert into public.story_characters (id, story_id, user_id, name) values
  ('48400000-0000-4000-8000-0000000000c1', '00000000-0000-4000-9000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'Mara'),
  ('48400000-0000-4000-8000-0000000000c2', '00000000-0000-4000-9000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'Teo');
insert into public.story_character_relationships (story_id, user_id, from_character_id,
  to_character_id, kind)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
  '48400000-0000-4000-8000-0000000000c1', '48400000-0000-4000-8000-0000000000c2', 'friend_of');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  deleted_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'cnt84a01', 1,
   'Unu', 'x', 1, null),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'cnt84a02', 2,
   'Doi', 'x', 1, now());
insert into public.story_ideas (story_id, user_id, kind, body, done_at) values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'question',
   'Who counts the children?', null),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'idea',
   'A lift that sings.', null),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'todo',
   'Name the choir.', now());

/* ---------- 1. The writer's own story ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
create temp table counted as select public.atlas_section_counts('statia-meteo-seed01') as answer;
grant select on counted to authenticated, anon;
select is((select answer ->> 'outcome' from counted), 'ok', 'the writer gets the counts of their own story');
select is((select (answer ->> 'characters')::int from counted), 2, 'both characters are counted');
select is((select (answer ->> 'relationships')::int from counted), 1, 'the relationship is counted');
select is((select (answer ->> 'world')::int from counted), 0, 'a story world with no entries counts 0');
select is((select (answer ->> 'storyline')::int from counted), 1,
  'only the live chapter is counted on the storyline, not the deleted one');
select is((select (answer ->> 'ideas')::int from counted), 2, 'a done idea leaves the count');
select is((select (answer ->> 'readers')::int from counted), 2, 'two areas are on for readers');
select ok(not ((select answer from counted) ? 'user_id'), 'the answer never carries the user ID');

/* ---------- 2. Someone else, and a visitor ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.atlas_section_counts('statia-meteo-seed01') ->> 'outcome', 'not_found',
  'another member learns nothing about a story that isn''t theirs');
select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
select throws_ok($$ select public.atlas_section_counts('statia-meteo-seed01') $$, '42501', null,
  'a visitor can''t call it');

select * from finish();
rollback;
