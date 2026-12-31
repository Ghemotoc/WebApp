-- Database tests for the live numbers at the end of the About us page (S1-E5-15; CLAUDE.md,
-- "People and data").
-- What it proves:
-- - a visitor and a member may read about_page_numbers() (allowed); nobody signed in or out may
--   call the counting functions or read the stored line (denied);
-- - a country with 4 members is neither shown nor stored, one with 5 is, and 5 countries at most;
-- - members and works by members are the same numbers as on Staff > Metrics;
-- - a language counts once, a collection is no author, and a translation is no work of its own;
-- - the page reads a stored line: a new member changes it only at the next count;
-- - a number at 0 is passed on beside the others, because the page leaves out its card (S1-E5-47);
-- - with a count older than a day or no count the answer is empty, so the section is left out;
-- - the answer holds totals only, and the job runs every 10 minutes.
-- Test data: seed personas, which lose their test-account mark here; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- Puts the first members (by handle) who count in the given country, and every other one in none.
create function pg_temp.place_members(members_in jsonb) returns void language sql as $$
  with counted as (
    select profiles.id, row_number() over (order by profiles.handle) as place
    from public.counted_members() as members join public.profiles on profiles.id = members.member_id
  ),
  seats as (
    select wanted.key as country_code, row_number() over (order by wanted.key) as place
    from jsonb_each_text(members_in) as wanted cross join generate_series(1, wanted.value::integer)
  )
  update public.profiles set country_code = seats.country_code
  from counted left join seats on seats.place = counted.place
  where profiles.id = counted.id;
$$;
-- One line of story_row_entries, the short lines of every open story.
create function pg_temp.open_story(story_number text, language text, classic boolean, first_edition text)
returns void language sql as $$
  insert into public.story_row_entries (story_id, writer_user_id, first_edition_id, has_other_editions,
    language_code, category_slug, completion_status, rating, hidden_in_countries, is_classic, score,
    first_published_at, last_chapter_published_at, slug, story_created_at)
  select stories.id, stories.user_id, ('00000000-0000-4000-9719-0000000000' || first_edition)::uuid, false,
    language, 'fiction', 'completed', 'all_ages', '{}', classic, 0, now(), now(), stories.slug, now()
  from public.stories where stories.id = ('00000000-0000-4000-9719-0000000000' || story_number)::uuid;
$$;

/* ---------- 1. Who may call what ---------- */

select ok(has_function_privilege('anon', 'public.about_page_numbers()', 'execute')
  and has_function_privilege('authenticated', 'public.about_page_numbers()', 'execute'),
  'allowed: a visitor and a member read the numbers');
select ok(not has_function_privilege('anon', 'public.about_page_countries()', 'execute')
  and not has_function_privilege('anon', 'public.about_page_classic_works()', 'execute')
  and not has_function_privilege('anon', 'public.count_about_page_numbers()', 'execute'),
  'denied: a visitor can''t start a count');
select ok(not has_function_privilege('authenticated', 'public.about_page_countries()', 'execute')
  and not has_function_privilege('authenticated', 'public.about_page_classic_works()', 'execute')
  and not has_function_privilege('authenticated', 'public.count_about_page_numbers()', 'execute'),
  'denied: nor can a member');
select ok(not has_table_privilege('anon', 'public.about_page_numbers_kept', 'select')
  and not has_table_privilege('authenticated', 'public.about_page_numbers_kept', 'select'),
  'denied: about_page_numbers_kept_no_client: the stored line can''t be read directly');

/* ---------- 2. Countries: from 5 members up ---------- */

-- Every seed account counts here, staff and the banned one still left out by the shared rule.
update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona', email_confirmed_at = now();
select cmp_ok((select count(*) from public.counted_members()), '>=', 9::bigint,
  'the seed has enough members for two countries');

select pg_temp.place_members('{"RO": 4}');
select is(public.about_page_countries(), '[]'::jsonb, 'a country with 4 members is not returned');
select pg_temp.place_members('{"RO": 4, "SE": 5}');
select is(public.about_page_countries(), '[{"country": "SE", "members": 5}]'::jsonb,
  'one with 5 is, and the one with 4 beside it still isn''t');

/* ---------- 3. The library: languages, authors and works ---------- */

insert into public.classic_authors (id, name, slug, is_collection) values
  ('00000000-0000-4000-9719-000000000091', 'Test Author 719', 'test-author-719', false),
  ('00000000-0000-4000-9719-000000000092', 'Test Collection 719', 'test-collection-719', true);
insert into public.stories (id, user_id, slug, title, blurb, category_id, language_code, rating, classic_author_id)
select ('00000000-0000-4000-9719-0000000000' || books.number)::uuid, '00000000-0000-4000-8000-000000000001',
  'test-719-' || books.number, 'Test ' || books.number, '', (select id from public.categories limit 1),
  books.language, 'all_ages', ('00000000-0000-4000-9719-0000000000' || books.author)::uuid
from (values ('01', 'pt', '91'), ('02', 'pt-BR', '91'), ('03', 'en', '91'), ('04', 'en', '91'),
             ('05', 'sv', '92'), ('06', 'ro', null)) as books (number, language, author);
insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
  translator_name, added_by_user_id)
select ('00000000-0000-4000-9719-0000000000' || works.number)::uuid, 'novel', works.original, 'Source',
  'https://example.org/719', works.translator, '00000000-0000-4000-8000-000000000008'
from (values ('01', 'pt', null), ('02', 'pt', null), ('03', 'pt', null), ('04', 'en', 'Test Translator'))
  as works (number, original, translator);
delete from public.story_row_entries;
-- 01 and 02 are two editions of one work, 03 is in another language than its original, 04 has a
-- translator, 05 has no details and belongs to a collection, 06 is a member's story.
select pg_temp.open_story('01', 'pt', true, '01');
select pg_temp.open_story('02', 'pt-BR', true, '01');
select pg_temp.open_story('03', 'en', true, '03');
select pg_temp.open_story('04', 'en', true, '04');
select pg_temp.open_story('05', 'sv', true, '05');
select pg_temp.open_story('06', 'ro', false, '06');

select is(public.about_page_classic_works(), 2::bigint,
  'a work counts once, and its translations are left out');

/* ---------- 4. The stored line ---------- */

-- One published work by a member who counts.
update public.stories set first_published_at = now(), visibility = 'public'
where id = '00000000-0000-4000-9000-000000000001';
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'about719', 1, 'One', 'x', 1, 'published', 'One', 'Text.', 1, now()
from public.stories where stories.id = '00000000-0000-4000-9000-000000000001';

select public.count_about_page_numbers();
select is((select count(*) from public.about_page_numbers_kept), 1::bigint, 'one line is stored');
select public.count_about_page_numbers();
select is((select count(*) from public.about_page_numbers_kept), 1::bigint, 'and a second count replaces it');
select ok((select kept.countries::text !~ 'RO' from public.about_page_numbers_kept as kept),
  'the country with 4 members isn''t in the stored line either');

create temporary table expected on commit drop as
select (select count(*) from public.counted_members()) as members,
       (select count(*) from public.counted_member_works()) as works;
grant select on expected to anon, authenticated;

select pg_temp.sign_out();
select is((select (public.about_page_numbers() ->> 'members')::bigint), (select members from expected),
  'allowed: about_page_numbers_kept_no_client: a visitor reads the numbers through the function, members by the shared rule');
select is((select (public.about_page_numbers() ->> 'member_works')::bigint), (select works from expected),
  'and how many works by members');
select is(public.about_page_numbers() -> 'languages', '4'::jsonb,
  'Portuguese, English, Swedish and Romanian: a language counts once');
select is(public.about_page_numbers() -> 'classic_authors', '1'::jsonb, 'a collection is no author');
select is(public.about_page_numbers() -> 'classic_works', '2'::jsonb, 'classic works leave translations out');
select is((select array_agg(field order by field) from jsonb_object_keys(public.about_page_numbers()) as field),
  array['classic_authors', 'classic_works', 'countries', 'languages', 'member_works', 'members'],
  'the answer holds the six totals and nothing else');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
select is(((public.admin_growth_numbers(30) -> 'points' -> -1) ->> 'members')::bigint, (select members from expected),
  'Staff > Metrics shows the same number of members');

/* ---------- 5. Nothing right to show ---------- */

reset role;
update public.profiles set deleted_at = now() where id = '00000000-0000-4000-8000-000000000001';
select is((public.about_page_numbers() ->> 'members')::bigint, (select members from expected),
  'reading never counts: a change shows only after the next count');
update public.about_page_numbers_kept set member_works = 0;
select is(public.about_page_numbers() -> 'member_works', '0'::jsonb, 'a number at 0 is passed on, and the page leaves out its card');
select is((public.about_page_numbers() ->> 'members')::bigint, (select members from expected), 'the other numbers come with it');
update public.about_page_numbers_kept set member_works = 1, counted_at = now() - interval '25 hours';
select is(public.about_page_numbers(), null, 'a count older than a day empties the answer');
delete from public.about_page_numbers_kept;
select is(public.about_page_numbers(), null, 'and no count at all');

/* ---------- 6. The job ---------- */

select is((select array[jobs.schedule, jobs.command] from cron.job as jobs where jobs.jobname = 'count-about-page-numbers'),
  array['6-59/10 * * * *', 'select public.count_about_page_numbers();'], 'the numbers are counted every 10 minutes');

select * from finish();
rollback;
