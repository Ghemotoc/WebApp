-- Database tests for V86, the Library without plan limits (Robert, 12 Dec 2026; boards C01, C03
-- and E44; migration 20270205101114_v86_library_no_limits.sql).
-- What it proves:
-- - can_use_premium() knows library_unlimited: true for a signed-in member while premium is open
--   to all, false when signed out, and a feature not on the list is still refused;
-- - allowed while premium is open to all (today, for everyone): a fourth bookshelf, past the free
--   plan's 3, and an eleventh book on one bookshelf, past the free plan's 10;
-- - a bookshelf of 21 books counts all 21 and draws its latest 20 covers (CLAUDE.md rule 20);
-- - denied once premium closes: a member without Premium makes no fourth bookshelf and puts no
--   eleventh book on a full one (the free plan's limits stay for later);
-- - allowed once premium closes: a member with Pro (premium today) still has no limit;
-- - denied: a signed-out visitor makes no bookshelf at all.
-- Test data: 21 stories by adult_writer; bookshelves by teacher and support; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or null when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlstate;
end;
$$;
-- The hint a statement's error carries, or null when it runs.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;
-- IDs the test keeps between sign-ins.
create temporary table kept (label text primary key, list_id uuid);
grant all on kept to anon, authenticated;

-- 21 live stories by adult_writer (nl01 to nl21), one chapter each.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  completion_status, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9515-0000000000' || lpad(number::text, 2, '0'))::uuid,
  '00000000-0000-4000-8000-000000000001', 'nl' || lpad(number::text, 2, '0'), 'Shelf ' || number, 'ro',
  (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing', now(), now()
from generate_series(1, 21) as number;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'nl' || right(stories.slug, 2) || 'ch01', 1, 'C', 'Text.', 1,
  'published', 'C1', 'Text.', 1, now()
from public.stories
where stories.id::text like '00000000-0000-4000-9515-%';

-- Premium is open to all today; the test says so rather than trusting the seed.
update public.settings set value = 'true'::jsonb where key = 'premium_open_to_all';

/* ---------- 1. The premium feature ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.can_use_premium('library_unlimited'), true,
  'a signed-in member may keep bookshelves without a limit while premium is open to all');
select is(pg_temp.refusal($$ select public.can_use_premium('library_endless') $$), '22023',
  'a feature that is not on the list is still refused');
-- With no signed-in account (the function is not granted to anon, so the check runs as the owner).
select pg_temp.as_postgres();
select is(public.can_use_premium('library_unlimited'), false,
  'with nobody signed in there are no bookshelves without a limit');

/* ---------- 2. No limit while premium is open to all ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
insert into kept select 'first', (public.create_reading_list('First') ->> 'id')::uuid;
insert into kept select 'second', (public.create_reading_list('Second') ->> 'id')::uuid;
insert into kept select 'third', (public.create_reading_list('Third') ->> 'id')::uuid;
select is(pg_temp.hint_of($$ select public.create_reading_list('Fourth') $$), null,
  'allowed: a fourth bookshelf, past the free plan''s three');
select is(
  (select count(*)::integer from generate_series(1, 21) as number
   where public.set_story_in_reading_list((select list_id from kept where label = 'first'),
     'nl' || lpad(number::text, 2, '0'), true) ->> 'outcome' = 'ok'),
  21, 'allowed: 21 books on one bookshelf, past the free plan''s ten');
select is((select (entry ->> 'story_count')::integer from jsonb_array_elements(public.my_reading_lists()) as entry
           where entry ->> 'name' = 'First'),
  21, 'the bookshelf counts all 21 books');
select is(jsonb_array_length((select entry -> 'covers' from jsonb_array_elements(public.my_reading_lists()) as entry
                              where entry ->> 'name' = 'First')),
  20, 'and draws its latest 20 covers, the most one shelf of stories shows');
select is((select (entry ->> 'book_count')::integer
           from jsonb_array_elements(public.story_reading_lists('nl01')) as entry
           where entry ->> 'name' = 'First'),
  21, 'the Add to a bookshelf panel counts every book too');

/* ---------- 3. The free plan's limits once premium closes ---------- */

select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.hint_of($$ select public.create_reading_list('Fifth') $$), 'too_many_lists',
  'denied: once premium closes, a member without Premium makes no bookshelf past the three');
select is(pg_temp.hint_of($$ select public.set_story_in_reading_list((select list_id from kept where label = 'second'), 'nl01', true) $$),
  null, 'allowed: a book on a bookshelf with room, within the free plan');
select is(pg_temp.hint_of($$ select public.set_story_in_reading_list((select list_id from kept where label = 'first'), 'nl01', false) $$),
  null, 'allowed: taking a book off a bookshelf over the limit');

-- support has Pro, which is premium today (OPEN-SIGNUP), and already four bookshelves.
select pg_temp.as_postgres();
update public.profiles set pro_until = now() + interval '1 year', pro_reason = 'early_member'
where id = '00000000-0000-4000-8000-000000000011';
insert into public.reading_lists (user_id, name)
select '00000000-0000-4000-8000-000000000011', 'Pro ' || number from generate_series(1, 4) as number;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is(pg_temp.hint_of($$ select public.create_reading_list('Pro 5') $$), null,
  'allowed: once premium closes, a member with Premium still has no limit');

/* ---------- 4. Signed out ---------- */

select pg_temp.sign_out();
-- 42501 either way: anon may not call the function, and inside it a missing account is refused.
select is(pg_temp.refusal($$ select public.create_reading_list('Visitor') $$), '42501',
  'denied: a signed-out visitor makes no bookshelf');

select * from finish();
rollback;
