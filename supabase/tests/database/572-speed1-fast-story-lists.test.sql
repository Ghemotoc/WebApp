-- Database tests for the quick story lists (SPEED-1, part 1; Robert, 22 Dec 2026: "The site is very
-- slow"). The speed work writes two rules a second time, as tests on a whole set, so these tests
-- hold the copies to the originals:
-- - listed_story_ids() holds the same stories as list_holds_story() for every kind of list;
-- - readable_chapter_ids() holds the same chapters as chapter_is_readable();
-- - asking about a few stories (only_story_ids) never lets in one the whole list leaves out;
-- - the page's total stays right on an empty list and past the end;
-- - writing_right_now() leaves the classics account out however much it published;
-- - nobody can call the internal functions from the app.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', persona_id, 'role', 'authenticated')::text, true);
$$;

-- Step 1: six stories of adult_writer's, each different in one thing the lists look at.
-- 01 a classic, 02 completed with a score, 03 hidden by moderators, 04 private, 05 rated 18+,
-- 06 with a recipe chapter, a hidden chapter and a draft.
create temporary table made (number integer primary key, id uuid not null);
insert into made select number, ('00000000-0000-4000-9565-00000000000' || number)::uuid
from generate_series(1, 6) as number;
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9565-0000000000a1', 'Ion Creangă', 1889);
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, visibility, completion_status, classic_author_id)
select made.id, '00000000-0000-4000-8000-000000000001', 'speed565-' || made.number,
  'Speed ' || made.number, 'ro', (select id from public.categories where slug = 'fiction'),
  case when made.number = 5 then '18_plus' else 'all_ages' end::public.story_rating,
  now() - made.number * interval '1 day', now(),
  case when made.number = 4 then 'private' else 'public' end::public.story_visibility,
  case when made.number = 2 then 'completed' else 'ongoing' end::public.completion_status,
  case when made.number = 1 then '00000000-0000-4000-9565-0000000000a1'::uuid end
from made;
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at)
select ('00000000-0000-4000-9566-0000000000' || made.number || chapter_number)::uuid, made.id,
  '00000000-0000-4000-8000-000000000001', 'sp565' || made.number || '0' || chapter_number,
  chapter_number, 'Unu', 'x', 1, 'published', 'Unu', 'Un capitol.', 2, now()
from made cross join generate_series(1, 3) as chapter_number;
update public.chapters set layout = 'recipe' where code = 'sp565601';
update public.chapters set status = 'draft', published_body = null, first_published_at = null
where code = 'sp565603';
update public.chapters set own_rating = '18_plus' where code = 'sp565201';
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
select '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'story', made.id, 'hidden', 'A test' from made where made.number = 3;
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'chapter', '00000000-0000-4000-9566-000000000062', 'hidden', 'A test');
insert into public.story_scores (story_id, score, computed_at)
select made.id, 7, now() from made where made.number = 2
on conflict (story_id) do update set score = excluded.score;
insert into public.library_entries (user_id, story_id, shelf)
select '00000000-0000-4000-8000-000000000002', made.id, 'reading' from made where made.number in (2, 3);
insert into public.follows_users (user_id, followed_user_id)
values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001')
on conflict do nothing;

-- Step 2: a list as the original rule gives it: the open list, one story at a time.
create function pg_temp.agrees(list_kind text, list_key text) returns boolean language sql as $$
  select not exists (
    (select story_id from public.listed_story_ids(list_kind, list_key, null, null, null)
     except
     select open_list.story_id from public.listed_story_ids('popular', null, null, null, null) as open_list
     join public.stories on stories.id = open_list.story_id
     where public.list_holds_story(stories, list_kind, list_key))
    union all
    (select open_list.story_id from public.listed_story_ids('popular', null, null, null, null) as open_list
     join public.stories on stories.id = open_list.story_id
     where public.list_holds_story(stories, list_kind, list_key)
     except
     select story_id from public.listed_story_ids(list_kind, list_key, null, null, null)));
$$;

-- 1 to 11. Every list with its own quick test, for a reader who is 17.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select ok(pg_temp.agrees('completed', null), 'Completed holds the stories the rule names');
select ok(pg_temp.agrees('classics', null), 'so does Classics');
select ok(pg_temp.agrees('category', 'fiction'), 'and a category');
select ok(pg_temp.agrees('trending', null), 'and Trending');
select ok(pg_temp.agrees('rising', null), 'and New and rising');
select ok(pg_temp.agrees('tag', 'fantasy'), 'and a tag');
select ok(pg_temp.agrees('writer', (select handle from public.profiles
  where id = '00000000-0000-4000-8000-000000000001')), 'and a writer''s stories');
select ok(pg_temp.agrees('following', null), 'and the writers someone follows');
select ok(pg_temp.agrees('classic_author', '00000000-0000-4000-9565-0000000000a1'), 'and an author''s works');
select ok(pg_temp.agrees('cookbooks', 'recipes'), 'and Cookbooks and guides');
select ok(pg_temp.agrees('shared', null), 'and Most shared this week');

-- 12 to 15. The lists aren't empty, so the tests above compare something.
select is((select count(*) from public.listed_story_ids('completed', null, null, null, null)
  where story_id in (select id from made)), 1::bigint, 'the completed story is in Completed');
select is((select count(*) from public.listed_story_ids('cookbooks', 'recipes', null, null, null)
  where story_id in (select id from made)), 1::bigint, 'the story with a recipe is in Cookbooks and guides');
select is((select count(*) from public.listed_story_ids('library', 'reading', null, null, null)
  where story_id in (select id from made)), 1::bigint,
  'a library shelf holds the kept story and not the one moderators hid');
select is_empty($$ select * from public.listed_story_ids('classic_author', 'not-an-id', null, null, null) $$,
  'an author''s list with a wrong key is empty');

-- 16 and 17. A few stories only: the same answer as the whole list, cut to those stories.
select results_eq(
  $$ select number from made join public.listed_story_ids('popular', null, null, null, null, null,
       array(select id from made)) as listed on listed.story_id = made.id order by number $$,
  $$ values (1), (2), (6) $$,
  'asked about six stories, the list leaves out the hidden, the private and the 18+ one');
select is_empty($$ select * from public.listed_story_ids('popular', null, null, null, null, null, '{}'::uuid[]) $$,
  'asked about no story, it answers with none');

-- 18 to 20. Readable chapters, for a reader, a visitor and the writer.
create function pg_temp.chapters_agree() returns boolean language sql as $$
  select not exists (
    select 1 from public.chapters
    where public.chapter_is_readable(chapters.id)
      <> (chapters.id in (select chapter_id from public.readable_chapter_ids(chapters.story_id))));
$$;
select ok(pg_temp.chapters_agree(), 'both chapter rules agree for a 17-year-old');
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select ok(pg_temp.chapters_agree(), 'and for a visitor');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select ok(pg_temp.chapters_agree(), 'and for the writer, whose private story opens');

-- 21 and 22. The total.
select is(public.browse_stories('writer', 'nobody_at_all_565') ->> 'total', '0', 'an empty list counts 0');
select is(public.browse_stories('popular', page_offset => 5000) ->> 'total',
  public.browse_stories('popular') ->> 'total', 'a page past the end still says how many there are');

-- 23. Writing right now: the classics account never counts, however many chapters came out today.
update public.feature_flags set is_enabled = true where key = 'writing_now_row';
create temporary table counted as select public.writing_right_now() ->> 'count' as before_classics;
update public.settings set value = to_jsonb((select handle from public.profiles
  where id = '00000000-0000-4000-8000-000000000001')) where key = 'classics_account_handle';
select is((public.writing_right_now() ->> 'count')::integer, (select before_classics::integer - 1 from counted),
  'an account that published today stops counting once it is the classics account');

-- 24 and 25. Nobody calls the internal functions from the app.
select set_config('role', 'anon', true);
select throws_ok($$ select * from public.listed_story_ids('popular', null, null, null, null) $$,
  '42501', null, 'a visitor can''t call the list of IDs');
select throws_ok($$ select * from public.readable_chapter_ids('00000000-0000-4000-9565-000000000001') $$,
  '42501', null, 'or the list of readable chapters');

select * from finish();
rollback;
