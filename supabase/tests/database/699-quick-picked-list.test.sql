-- Database tests for the quick "Picked for you" and library lists (S1-E5-27).
-- listed_story_ids() now looks up once what a member picked, or whose library is asked for, and
-- tests the whole set of stories against it. These tests check that:
-- - both lists hold exactly the stories that the rule in words, list_holds_story(), names;
-- - a visitor and a member without picks get an empty list;
-- - a story above the reader's age, a hidden or removed one and a blocked writer's stay out, live;
-- - a library shows only to the readers its owner lets in, and stays shut when the owner is under 18,
--   after a block in either direction and when moderators hid the profile.
begin;

create extension if not exists pgtap with schema extensions;

select plan(35);

create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('request.jwt.claims', case when persona_number is null then '{"role": "anon"}'
    else json_build_object('sub', '00000000-0000-4000-8000-0000000000' || persona_number,
                           'role', 'authenticated')::text end, true);
$$;

-- Step 1: seven stories of adult_writer's (01), all in one category unless said otherwise.
-- 1 plain, 2 rated 18+, 3 hidden by moderators, 4 private, 5 in another category with the picked
-- topic, 6 in another category without it, 7 rated 16+.
create temporary table made (number integer primary key, id uuid not null);
insert into made select number, ('00000000-0000-4000-9699-00000000000' || number)::uuid
from generate_series(1, 7) as number;
grant select on made to anon, authenticated;
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, visibility)
select made.id, '00000000-0000-4000-8000-000000000001', 'picked699-' || made.number,
  'Picked ' || made.number, 'en',
  (select id from public.categories
   where slug = case when made.number in (5, 6) then 'poetry' else 'fiction' end),
  case made.number when 2 then '18_plus' when 7 then '16_plus' else 'all_ages' end::public.story_rating,
  now() - made.number * interval '1 day', now(),
  case when made.number = 4 then 'private' else 'public' end::public.story_visibility
from made;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select made.id, '00000000-0000-4000-8000-000000000001', 'pk69900' || made.number, 1, 'One', 'x', 1,
  'published', 'One', 'A chapter.', 2, now()
from made;
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'story',
  (select id from made where number = 3), 'hidden', 'A test');
insert into public.story_tags (story_id, tag_id, user_id)
select made.id, (select id from public.tags order by id limit 1), '00000000-0000-4000-8000-000000000001'
from made where made.number = 5;

-- Step 2: teen_17 (02), kid_14_ok (03) and pending_check (05, an adult) like fiction and the topic;
-- failed_check (06) picked nothing, and owner (08) only what they write.
delete from public.reading_preferences;
insert into public.reading_preferences (user_id, preference_kind, category_id)
select ('00000000-0000-4000-8000-0000000000' || reader)::uuid, kind,
  (select id from public.categories where slug = 'fiction')
from (values ('02', 'read'), ('03', 'read'), ('05', 'read'), ('08', 'write')) as likes (reader, kind);
insert into public.reading_preferences (user_id, preference_kind, tag_id)
select ('00000000-0000-4000-8000-0000000000' || reader)::uuid, 'topic',
  (select id from public.tags order by id limit 1)
from unnest(array['02', '03', '05']) as reader;

-- Step 3: every one of the seven is on four members' shelves. Everyone may see support's (11), an
-- adult; teacher's (07) opens to the people they follow, here only kid_14_ok; failed_check's (06) is
-- closed. teen_17's (02) says "everyone", which a member under 18 can't choose: it is set
-- here directly, to show that the library stays shut all the same.
delete from public.library_entries;
insert into public.library_entries (user_id, story_id, shelf)
select ('00000000-0000-4000-8000-0000000000' || reader)::uuid, made.id, 'reading'
from made cross join unnest(array['02', '06', '07', '11']) as reader;
update public.profiles set library_visible_to = 'everyone' where handle in ('support', 'teen_17');
update public.profiles set library_visible_to = 'people_i_follow' where handle = 'teacher';
update public.profiles set library_visible_to = 'only_me' where handle = 'failed_check';
insert into public.follows_users (user_id, followed_user_id)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000003')
on conflict do nothing;

-- The numbers of our seven stories that a list holds for the reader who is signed in.
create function pg_temp.held(list_kind text, list_key text default null) returns integer[] language sql as $$
  select coalesce(array_agg(made.number order by made.number), '{}')
  from public.listed_story_ids(list_kind, list_key, null, null, null) as listed
  join made on made.id = listed.story_id;
$$;

-- The same list as the rule in words gives it, one story at a time (as in test 572).
create function pg_temp.agrees(list_kind text, list_key text) returns boolean language sql as $$
  with quick as (
    select story_id from public.listed_story_ids(list_kind, list_key, null, null, null)
  ), in_words as (
    select open_list.story_id
    from public.listed_story_ids('popular', null, null, null, null) as open_list
    join public.stories on stories.id = open_list.story_id
    where public.list_holds_story(stories, list_kind, list_key)
  )
  select not exists ((table quick except table in_words) union all (table in_words except table quick));
$$;

/* ---------- 1. Picked for you ---------- */

select pg_temp.sign_in('05');
select is(pg_temp.held('picked'), array[1, 2, 5, 7], 'an adult gets the category and the topic they picked, 18+ too');
select ok(pg_temp.agrees('picked', null), 'the same stories as the rule in words');
select pg_temp.sign_in('02');
select is(pg_temp.held('picked'), array[1, 5, 7], 'a 17-year-old gets the 16+ story, not the 18+ one');
select ok(pg_temp.agrees('picked', null), 'as the rule in words says');
select pg_temp.sign_in('03');
select is(pg_temp.held('picked'), array[1, 5], 'a 14-year-old gets neither');
select ok(pg_temp.agrees('picked', null), 'as the rule in words says too');
select pg_temp.sign_in('06');
select is(public.browse_stories('picked') -> 'stories', '[]'::jsonb, 'a member without picks gets an empty list');
select is(public.browse_stories('picked') ->> 'total', '0', 'and a total of 0');
select pg_temp.sign_in('08');
select is(public.browse_stories('picked') ->> 'total', '0', 'what someone writes is not what they like to read');
select pg_temp.sign_in(null);
select is(public.browse_stories('picked') ->> 'total', '0', 'a visitor gets an empty list');

-- Live: a story that moderators hide, and a writer someone blocks, leave at once.
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'story',
  (select id from made where number = 1), 'removed', 'A test');
select pg_temp.sign_in('02');
select is(pg_temp.held('picked'), array[5, 7], 'a story that was just removed is gone');
select is(pg_temp.held('reader_library', 'support'), array[5, 6, 7], 'from a library too');
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000001');
select pg_temp.sign_in('03');
select is(pg_temp.held('picked'), '{}'::integer[], 'after a block the writer''s stories are gone');
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000003';

/* ---------- 2. A member's library on their page ---------- */

select pg_temp.sign_in(null);
select is(pg_temp.held('reader_library', 'support'), array[5, 6], 'a visitor sees an open library without 16+ and 18+');
select ok(pg_temp.agrees('reader_library', 'support'), 'the same stories as the rule in words');
select is(pg_temp.held('reader_library', 'teacher'), '{}'::integer[], 'and nothing of one that isn''t open to them');
select is(public.browse_stories('reader_library', 'nobody_here_699') ->> 'total', '0', 'nor of a name nobody has');
select pg_temp.sign_in('03');
select is(pg_temp.held('reader_library', 'teacher'), array[5, 6], 'someone the owner follows sees it');
select pg_temp.sign_in('02');
select is(pg_temp.held('reader_library', 'teacher'), '{}'::integer[], 'someone the owner doesn''t follow doesn''t');
select is(pg_temp.held('reader_library', 'failed_check'), '{}'::integer[], 'nobody sees a closed library');
select pg_temp.sign_in('06');
select is(pg_temp.held('reader_library', 'failed_check'), array[2, 5, 6, 7], 'except its owner');
select ok(pg_temp.agrees('reader_library', 'failed_check'), 'as the rule in words says');

-- Shut: the owner is under 18, whatever the setting says (Robert, 4 Dec 2026).
select pg_temp.sign_in(null);
select is(public.browse_stories('reader_library', 'teen_17') ->> 'total', '0',
  'the library of a member under 18 stays shut for a visitor, even when it says everyone');
select pg_temp.sign_in('05');
select is(public.browse_stories('reader_library', 'teen_17') ->> 'total', '0', 'and for a grown-up member');
select is(public.get_writer_profile('teen_17') -> 'library_open', 'false'::jsonb, 'and their page says so');
select pg_temp.sign_in('02');
select is(pg_temp.held('reader_library', 'teen_17'), array[5, 6, 7], 'they still see their own');

-- "People I follow" is the widest choice under 18, and it works as for everyone.
update public.profiles set library_visible_to = 'people_i_follow' where handle = 'teen_17';
insert into public.follows_users (user_id, followed_user_id)
values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003')
on conflict do nothing;
select pg_temp.sign_in('03');
select is(pg_temp.held('reader_library', 'teen_17'), array[5, 6], 'a member under 18 can show it to the people they follow');
select pg_temp.sign_in(null);
select is(pg_temp.held('reader_library', 'teen_17'), '{}'::integer[], 'and a visitor still sees nothing');

-- Shut: a block, whoever made it.
select pg_temp.sign_in('05');
select is(pg_temp.held('reader_library', 'support'), array[2, 5, 6, 7], 'before the block a member sees the open library');
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000005', '00000000-0000-4000-8000-000000000011');
select is(public.browse_stories('reader_library', 'support') ->> 'total', '0', 'the library of someone the reader blocked is shut');
update public.blocks set user_id = blocked_user_id, blocked_user_id = user_id
where user_id = '00000000-0000-4000-8000-000000000005';
select is(public.browse_stories('reader_library', 'support') ->> 'total', '0', 'and so is that of someone who blocked the reader');
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000011';

-- Shut: a profile that moderators hid.
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000011', '00000000-0000-4000-8000-000000000008', 'profile',
  '00000000-0000-4000-8000-000000000011', 'hidden', 'A test');
select is(public.browse_stories('reader_library', 'support') ->> 'total', '0', 'a hidden profile shows no library');
select pg_temp.sign_in('11');
select is(pg_temp.held('reader_library', 'support'), array[2, 5, 6, 7], 'but its owner still sees it');

/* ---------- 3. Still internal ---------- */

select set_config('role', 'authenticated', true);
select throws_ok($$ select * from public.listed_story_ids('picked', null, null, null, null) $$,
  '42501', null, 'a member can''t call the list of IDs');
select ok(not has_function_privilege('authenticated', 'public.library_is_open_to(public.profiles, uuid)', 'execute')
  and not has_function_privilege('anon', 'public.library_is_open_to(public.profiles, uuid)', 'execute'),
  'nor may anyone ask whose library is open');

select * from finish();
rollback;
