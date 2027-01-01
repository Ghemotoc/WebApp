-- Database tests for the quick rows of stories (S1-E5-26, 25 Dec 2026).
-- A row on Home or Read comes from story_row_entries, a copy that a job writes every 10 minutes.
-- What these tests prove:
-- - the copy never decides who sees a story: someone too young, a blocked person and a reader in a
--   country where it is hidden don't get it, and neither does anyone once it is hidden, removed,
--   restricted, made private or rated 18+ after the copy was written (allowed and denied);
-- - the total beside "View" leaves the same stories out;
-- - a row holds the same stories in the same order as the list read the long way;
-- - See all pages, filters and sorts, a small library and an old copy are read the long way;
-- - a long row of 50, for a lower place on Read or Home (S1-E20-05), leaves the same stories out;
-- - a row stays full when many of its first stories have gone;
-- - nobody reads the copy or calls its functions from the app.
-- Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(61);

/* ---------- The readers and the stories ---------- */

-- Signs a persona in (null: a visitor), from a country with a genuine token (null: not known).
select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';
create function pg_temp.read_as(persona_id text, country text default null, page_language text default 'en')
returns void language sql as $$
  select set_config('request.jwt.claims', case when persona_id is null then '{"role": "anon"}'
      else json_build_object('sub', persona_id, 'role', 'authenticated')::text end, true),
    set_config('request.headers', (jsonb_build_object('accept-language', page_language)
      || case when country is null then '{}'::jsonb else jsonb_build_object('x-viewer-country',
           token || '.' || encode(extensions.hmac(token, 'test-signup-secret', 'sha256'), 'hex')) end)::text, true)
  from (select 'v1.' || country || '.' || extract(epoch from now())::bigint as token) as parts;
$$;
-- The writer of every story below is adult_writer; the readers are a visitor, teen_17, kid_14_ok
-- and teacher, a grown-up whose date of birth is known.
update public.profiles set birth_date = make_date(birth_year, 1, 1) where handle = 'teacher';
create function pg_temp.id_of(persona text) returns text language sql as $$
  select id::text from public.profiles where handle = persona;
$$;

-- 100 stories, number 1 the newest. All are Latin ("la"), so no seeded story joins their row.
create function pg_temp.story(number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-9698-' || lpad(number::text, 12, '0'))::uuid;
$$;
create function pg_temp.add_stories(first_number integer, last_number integer) returns void language sql as $$
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at)
  select pg_temp.story(number), '00000000-0000-4000-8000-000000000001', 'row698-' || number,
    'Row ' || number, 'la', (select id from public.categories where slug = 'fiction'), 'all_ages',
    now() - number * interval '1 minute', now() - number * interval '1 minute'
  from generate_series(first_number, last_number) as number;
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  select pg_temp.story(number), '00000000-0000-4000-8000-000000000001',
    'r698' || lpad(number::text, 4, '0'), 1, 'Unu', 'x', 1, 'published', 'Unu', 'Un capitol.', 2, now()
  from generate_series(first_number, last_number) as number;
$$;
-- The search words of 100 test stories aren't needed, and working them out takes 17 seconds: these
-- rows go in without their triggers.
set local session_replication_role = replica;
select pg_temp.add_stories(1, 100);
set local session_replication_role = origin;
update public.stories set rating = '18_plus' where id = pg_temp.story(2);
update public.stories set rating = '16_plus' where id = pg_temp.story(3);
update public.stories set hidden_in_countries = '{SE}' where id = pg_temp.story(4);
update public.stories set completion_status = 'completed' where id in (pg_temp.story(5), pg_temp.story(6));

-- Writes the copy as the job does. The tests have few stories, so the copy is then told that it
-- holds a large library's lines; without that, rows are read the long way.
create function pg_temp.write_copy() returns integer language plpgsql as $$
declare
  changed integer := public.refresh_story_row_entries();
begin
  update public.story_row_refreshes set line_count = 5000 where true;
  return changed;
end;
$$;

-- The Latin "Recently updated" row: the numbers of its stories, and its total.
create function pg_temp.row_numbers() returns integer[] language sql as $$
  select coalesce(array_agg(right(story ->> 'id', 12)::integer order by place), '{}')
  from jsonb_array_elements(public.browse_stories('updated', language => 'la') -> 'stories')
    with ordinality as answered (story, place);
$$;
create function pg_temp.row_total() returns integer language sql as $$
  select (public.browse_stories('updated', language => 'la') ->> 'total')::integer;
$$;

/* ---------- 1. A small library is read the long way ---------- */

select public.refresh_story_row_entries();
select pg_temp.add_stories(101, 101);
update public.stories set last_chapter_published_at = now() where id = pg_temp.story(101);
select pg_temp.read_as(null);
select is((pg_temp.row_numbers())[1], 101, 'in a small library a new story leads the row at once');
update public.stories set deleted_at = now() where id = pg_temp.story(101);

/* ---------- 2. Who sees what, with a fresh copy ---------- */

select pg_temp.write_copy();
select is(pg_temp.write_copy(), 0, 'a second run with nothing new writes nothing');
select ok(public.is_kept_story_row('updated', 21, 0), 'from now on a row comes from the copy');

select is((pg_temp.row_numbers())[1:4], '{1,4,5,6}', 'a visitor gets no 16+ or 18+ story');
select is(pg_temp.row_total(), 98, 'and the total doesn''t count them');
select is(cardinality(pg_temp.row_numbers()), 21, 'the row holds 21 stories');
select pg_temp.read_as(pg_temp.id_of('kid_14_ok'));
select is((pg_temp.row_numbers())[1:4], '{1,4,5,6}', 'nor does a 14-year-old');
select is(pg_temp.row_total(), 98, 'whose total doesn''t count them either');
select pg_temp.read_as(pg_temp.id_of('teen_17'));
select is((pg_temp.row_numbers())[1:4], '{1,3,4,5}', 'a 17-year-old gets the 16+ story, not the 18+ one');
select is(pg_temp.row_total(), 99, 'and the total says so');
select pg_temp.read_as(pg_temp.id_of('teacher'));
select is((pg_temp.row_numbers())[1:4], '{1,2,3,4}', 'a grown-up gets them both');
select is(pg_temp.row_total(), 100, 'and both count');
select pg_temp.read_as(null, 'SE');
select is((pg_temp.row_numbers())[1:3], '{1,5,6}', 'a visitor in Sweden doesn''t get the story hidden there');
select is(pg_temp.row_total(), 97, 'nor is it counted');
select pg_temp.read_as(null, 'NO');
select is((pg_temp.row_numbers())[1:3], '{1,4,5}', 'a visitor in Norway does');

/* ---------- 2b. A long row, for a lower place on Read or Home (S1-E20-05) ---------- */

-- The first 50 stories of the same row, and whether a story is among them.
create function pg_temp.long_row() returns integer[] language sql as $$
  select coalesce(array_agg(right(story ->> 'id', 12)::integer order by place), '{}')
  from jsonb_array_elements(public.browse_stories('updated', language => 'la', page_size => 50) -> 'stories')
    with ordinality as answered (story, place);
$$;
select ok(public.is_kept_story_row('updated', 50, 0), 'a row of 50 comes from the copy too');
select ok(not public.is_kept_story_row('updated', 60, 0), 'another length does not');
select ok(not public.is_kept_story_row('updated', 50, 50), 'nor does a row that starts further on');
select is(cardinality(pg_temp.long_row()), 50, 'the long row holds 50 stories');
select is((pg_temp.long_row())[1:21], pg_temp.row_numbers(), 'and starts with the 21 of the short one');
select is((public.browse_stories('updated', language => 'la', page_size => 50) ->> 'total')::integer,
  pg_temp.row_total(), 'with the same total');
select pg_temp.read_as(pg_temp.id_of('kid_14_ok'));
select is((pg_temp.long_row())[1:4], '{1,4,5,6}', 'a 14-year-old gets no 16+ or 18+ story in a long row');
select pg_temp.read_as(pg_temp.id_of('teacher'));
select is((pg_temp.long_row())[1:4], '{1,2,3,4}', 'a grown-up gets them both');
select pg_temp.read_as(null, 'SE');
select is((pg_temp.long_row())[1:3], '{1,5,6}', 'a visitor in Sweden doesn''t get the story hidden there');

/* ---------- 3. The same answer as the long way ---------- */

-- Reads a list from the copy and the long way (with the copy marked as old) and compares them.
create function pg_temp.same_both_ways(list_kind text, list_key text, first_languages text, wanted_language text)
returns boolean language plpgsql as $$
declare
  from_copy jsonb;
  long_way jsonb;
begin
  from_copy := public.browse_stories(list_kind, list_key, language => wanted_language, languages_first => first_languages);
  update public.story_row_refreshes set refreshed_at = now() - interval '61 minutes' where true;
  long_way := public.browse_stories(list_kind, list_key, language => wanted_language, languages_first => first_languages);
  update public.story_row_refreshes set refreshed_at = now() where true;
  return from_copy = long_way and jsonb_array_length(long_way -> 'stories') > 0;
end;
$$;
insert into public.story_scores (story_id, score) values (pg_temp.story(9), 8), (pg_temp.story(8), 9)
on conflict (story_id) do update set score = excluded.score;
insert into public.classic_authors (id, name, slug, died_year)
values ('00000000-0000-4000-9698-0000000000a1', 'Ovidius', 'ovidius-698', 17);
update public.stories set classic_author_id = '00000000-0000-4000-9698-0000000000a1'
where id in (pg_temp.story(10), pg_temp.story(2));
-- Story 12 is also in Romanian (story 103).
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, edition_of_story_id)
select pg_temp.story(103), stories.user_id, 'row698-103', 'Rând 12', 'ro', stories.category_id,
  stories.rating, stories.first_published_at, stories.last_chapter_published_at, stories.id
from public.stories where stories.id = pg_temp.story(12);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at,
  translation_of_chapter_id)
select pg_temp.story(103), chapters.user_id, 'r6980103', 1, 'Unu', 'x', 1, 'published', 'Unu',
  'Un capitol.', 2, now(), chapters.id
from public.chapters where chapters.story_id = pg_temp.story(12);
select pg_temp.write_copy();
select pg_temp.read_as(pg_temp.id_of('teen_17'), 'RO', 'ro');
select ok(pg_temp.same_both_ways('updated', null, null, null), 'Recently updated is the same both ways');
select ok(pg_temp.same_both_ways('new', null, null, 'la,ro'), 'so is New, in two languages');
select ok(pg_temp.same_both_ways('popular', null, 'la', null), 'and Popular, with a language first');
select ok(pg_temp.same_both_ways('trending', null, null, 'la'), 'and Trending');
select ok(pg_temp.same_both_ways('completed', null, null, 'la'), 'and Completed');
select ok(pg_temp.same_both_ways('classics', null, 'ro', null), 'and Classics');
select ok(pg_temp.same_both_ways('category', 'fiction', null, null), 'and a category');
select pg_temp.read_as(pg_temp.id_of('teacher'));
select ok(pg_temp.same_both_ways('classics', null, 'ro', null), 'and Classics for a grown-up');

-- A story in two languages stands in the row once, in the language of the page.
create function pg_temp.languages_shown() returns integer[] language sql as $$
  select array_agg(right(story ->> 'id', 12)::integer)
  from jsonb_array_elements(public.browse_stories('updated', language => 'la,ro') -> 'stories') as story
  where right(story ->> 'id', 12)::integer in (12, 103);
$$;
select pg_temp.read_as(null, null, 'ro');
select is(pg_temp.languages_shown(), '{103}', 'a Romanian page shows the Romanian edition only');
select pg_temp.read_as(null, null, 'en');
select is(pg_temp.languages_shown(), '{12}', 'an English page shows the first edition only');

/* ---------- 4. Changes since the copy was written ---------- */

-- The copy still holds every story below, so only the live check can keep it out.
select is((pg_temp.row_numbers())[1:6], '{1,4,5,6,7,8}', 'before the changes these six lead the row');
create temporary table counted as select pg_temp.row_total() as before_changes;
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'story', pg_temp.story(1), 'removed', 'A test');
select is((pg_temp.row_numbers())[1], 4, 'a story that moderators removed leaves the row at once');
insert into public.story_restrictions (user_id, story_id, restricted_by_user_id, reason)
values ('00000000-0000-4000-8000-000000000001', pg_temp.story(4), '00000000-0000-4000-8000-000000000008', 'A test');
select is((pg_temp.row_numbers())[1], 5, 'so does a restricted one');
update public.stories set rating = '18_plus' where id = pg_temp.story(5);
select is((pg_temp.row_numbers())[1], 6, 'and one that is now 18+');
update public.stories set visibility = 'private' where id = pg_temp.story(6);
select is((pg_temp.row_numbers())[1], 7, 'and one that its writer made private');
update public.stories set deleted_at = now() where id = pg_temp.story(7);
select is((pg_temp.row_numbers())[1], 8, 'and a deleted one');
select is(pg_temp.row_total(), (select before_changes - 5 from counted), 'and the total counts none of the five');
select pg_temp.read_as(null, 'SE');
update public.stories set hidden_in_countries = '{SE}' where id = pg_temp.story(8);
select is((pg_temp.row_numbers())[1], 9, 'a story just hidden in Sweden leaves the row there');
select pg_temp.read_as(pg_temp.id_of('teen_17'));
insert into public.blocks (user_id, blocked_user_id)
values (pg_temp.id_of('teen_17')::uuid, '00000000-0000-4000-8000-000000000001');
select is(pg_temp.row_total(), 0, 'after a block none of that writer''s stories shows or counts');
select is(pg_temp.long_row(), '{}', 'nor in a long row');
select pg_temp.read_as('00000000-0000-4000-8000-000000000001');
select is(pg_temp.row_total(), 98,
  'the writer still finds their own 18+, restricted and private stories, not the removed or deleted one');

/* ---------- 5. When the long way answers ---------- */

select pg_temp.read_as(null);
select pg_temp.add_stories(102, 102);
update public.stories set last_chapter_published_at = now() where id = pg_temp.story(102);
select is((pg_temp.row_numbers())[1], 8, 'a new story waits for the next run of the job');
select is(public.browse_stories('updated', language => 'la', page_size => 20) -> 'stories' -> 0 ->> 'id',
  pg_temp.story(102)::text, 'but See all has it at once');
select is(public.browse_stories('updated', language => 'la', highest_rating => '13_plus') -> 'stories' -> 0 ->> 'id',
  pg_temp.story(102)::text, 'and so has a list with a filter');
select pg_temp.write_copy();
select is((pg_temp.row_numbers())[1], 102, 'after the job it leads the row');
-- 20 of the first 60 go before the next run: a long row gives the 40 that are open, from the copy
-- (a story added after the copy was written isn't in it, which shows that the copy answered).
savepoint some_go;
select pg_temp.add_stories(104, 104);
update public.stories set last_chapter_published_at = now() where id = pg_temp.story(104);
update public.stories set deleted_at = now()
where id in (select pg_temp.story(number) from generate_series(9, 28) as number);
select is(cardinality(pg_temp.long_row()), 40, 'a long row with 20 stories gone gives the 40 that are open');
select is((pg_temp.long_row())[1], 102, 'still from the copy');
rollback to savepoint some_go;
-- Most of the first 60 go before the next run: the row is still full.
update public.stories set deleted_at = now()
where id in (select pg_temp.story(number) from generate_series(9, 70) as number);
select is(cardinality(pg_temp.row_numbers()), 21, 'a row whose first stories have gone is filled the long way');
select is((pg_temp.long_row())[1:21], pg_temp.row_numbers(), 'and so is a long one');
select cmp_ok(cardinality(pg_temp.long_row()), '>', 21, 'with more than the short one');

/* ---------- 6. Nobody reads the copy itself ---------- */

select is_empty($$
  select grantee, table_name, privilege_type from information_schema.role_table_grants
  where table_schema = 'public' and table_name in ('story_row_entries', 'story_row_refreshes')
    and grantee in ('anon', 'authenticated') $$, 'visitors and members hold no right on the copy');
select set_config('role', 'authenticated', true);
select throws_ok('select * from public.story_row_entries', '42501', null,
  'a member can''t read the lines (denied: story_row_entries_select_nobody)');
select throws_ok('select * from public.story_row_refreshes', '42501', null,
  'nor when they were written (denied: story_row_refreshes_select_nobody)');
select throws_ok($$ select public.kept_story_row('updated', null, null, null, null, null, null, 21) $$,
  '42501', null, 'or call the function behind the rows');
select throws_ok('select public.refresh_story_row_entries()', '42501', null, 'or the job');
-- The policies open the copy to nobody; only the functions behind the rows read it, as its owner.
select set_config('role', 'postgres', true);
select isnt_empty('select 1 from public.story_row_entries',
  'the functions behind the rows read the lines (allowed: story_row_entries_select_nobody)');
select isnt_empty('select 1 from public.story_row_refreshes',
  'and when they were written (allowed: story_row_refreshes_select_nobody)');

select * from finish();
rollback;
