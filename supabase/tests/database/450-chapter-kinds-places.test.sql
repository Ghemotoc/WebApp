-- Database tests for the reader's places by kind of chapter (CHAPTER-KINDS part b; Robert,
-- 30 Nov 2026).
-- What it proves:
-- - a place saved in the prologue says kind "prologue" with no number, and the next chapter is
--   chapter 1 (latest_place_json(), my_library(), my_discover_cards());
-- - a place in chapter one says chapter 1 of 2, though chapter one is the second place;
-- - a notification about the epilogue names it by kind (notification_json());
-- - chapter_kind_place_json() is internal: neither a member nor a visitor may call it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- A prologue, two chapters and an epilogue (the last) on adult_writer's "Stația meteo".
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status, kind)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'placepr1', 1, 'Înainte', 'Ceață.', 1, 'draft', 'prologue'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'placeon1', 2, 'Caietele', 'Ploaie.', 1, 'draft', 'chapter'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'placetw1', 3, 'Vântul', 'Vânt.', 1, 'draft', 'chapter'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'placeep1', 4, 'După', 'Soare.', 1, 'draft', 'epilogue');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.publish_chapter(code) from (values ('placepr1'), ('placeon1'), ('placetw1')) as codes (code);
select public.publish_chapter('placeep1', true);

-- 1. A place in the prologue.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.save_reading_position('statia-meteo-seed01', 'placepr1', 40, 'phone');
reset role;
select is(public.latest_place_json('00000000-0000-4000-9000-000000000001') ->> 'kind', 'prologue',
  'a place in the prologue says so');
select ok(public.latest_place_json('00000000-0000-4000-9000-000000000001') -> 'kind_number' = 'null'::jsonb,
  'with no number');
select is((public.latest_place_json('00000000-0000-4000-9000-000000000001') ->> 'next_kind_number')::integer, 1,
  'and the chapter after it is chapter 1');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_library() #>> '{places,statia-meteo-seed01,kind}', 'prologue',
  'the Library''s card says the prologue');
select is(public.my_discover_cards() #>> '{continue_reading,place,kind}', 'prologue',
  'and so does Discover''s Continue reading card');

-- 2. A place in chapter one, the second place: chapter 1 of 2. A transaction has one clock, so
-- the prologue's place moves a minute back first, to make the new one the latest.
reset role;
set local session_replication_role = replica;
update public.reading_positions set updated_at = updated_at - interval '1 minute';
set local session_replication_role = origin;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.save_reading_position('statia-meteo-seed01', 'placeon1', 40, 'phone');
reset role;
select is((public.latest_place_json('00000000-0000-4000-9000-000000000001') ->> 'kind_number')::integer, 1,
  'chapter one is chapter 1, though it is the second place');
select is((public.latest_place_json('00000000-0000-4000-9000-000000000001') ->> 'last_kind_number')::integer, 2,
  'and "of N" counts chapters only');

-- 3. A notification about the epilogue.
insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id)
select '00000000-0000-4000-8000-000000000007', 'new_chapter', array['00000000-0000-4000-8000-000000000001'::uuid], 1,
  chapters.story_id, chapters.id
from public.chapters where chapters.code = 'placeep1';
select is((select public.notification_json(notifications) #>> '{chapter,kind}' from public.notifications
           where chapter_id = (select id from public.chapters where code = 'placeep1')),
  'epilogue', 'a notification names the epilogue by its kind');

-- 4. The helper is internal.
select ok(not has_function_privilege('authenticated', 'public.chapter_kind_place_json(uuid)', 'execute'),
  'denied: a member can''t call the helper');
select ok(not has_function_privilege('anon', 'public.chapter_kind_place_json(uuid)', 'execute'),
  'denied: a visitor can''t call it either');

select * from finish();
rollback;
