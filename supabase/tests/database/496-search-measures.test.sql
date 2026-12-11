-- Database tests for the search measures (SEARCH-2e; doc "Search: smart search with typo fixes
-- and meaning", tab Stories; CLAUDE.md rule 1).
-- What it proves:
-- - count_search() adds one search to today's row for its size, with the correction and filter
--   counts, and refuses an unknown size;
-- - a visitor can count a search (anyone may), but nobody writes the table directly;
-- - policy search_counts_select_march_numbers: an admin reads the totals (allowed); a member,
--   a moderator and a visitor don't (denied);
-- - admin_search_measures() gives the admin this week's totals and refuses everyone else;
-- - purge_old_search_counts() deletes totals older than three years and keeps today's.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Today by the Romanian date, the day count_search() writes.
create temporary table today on commit drop as
select (now() at time zone 'Europe/Bucharest')::date as day;
grant select on today to anon, authenticated;

/* ---------- 1. Counting ---------- */

-- A visitor counts three searches: one found nothing, two found a few (one with corrected
-- spelling, one with filters read from the words).
select pg_temp.sign_out();
select lives_ok($$ select public.count_search('none', false, false) $$,
  'a visitor can count a search');
select public.count_search('few', true, false);
select public.count_search('few', false, true);
select throws_ok($$ select public.count_search('lots', false, false) $$, '22023', null,
  'an unknown size is refused');
select throws_ok($$ select public.count_search(null, false, false) $$, '22023', null,
  'and so is no size');
select throws_ok($$ insert into public.search_counts (counted_on, result_size, searches) values (current_date, 'many', 9) $$,
  '42501', null, 'nobody writes the table directly');
reset role;

select is((select searches from public.search_counts
           where counted_on = (select day from today) and result_size = 'none'), 1,
  'the search that found nothing is in today''s none row');
select is((select searches from public.search_counts
           where counted_on = (select day from today) and result_size = 'few'), 2,
  'the two that found a few share one row');
select is((select array[with_correction, with_filters] from public.search_counts
           where counted_on = (select day from today) and result_size = 'few'), array[1, 1],
  'with one corrected spelling and one set of filters');

/* ---------- 2. Who reads them ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok((select count(*) from public.search_counts) >= 2,
  'allowed: search_counts_select_march_numbers, an admin reads the totals');
select is((public.admin_search_measures() -> 0 ->> 'searches')::integer, 3,
  'admin_search_measures() gives this week''s searches');
select is((public.admin_search_measures() -> 0 ->> 'found_nothing')::integer, 1,
  'and how many found nothing');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*)::integer from public.search_counts), 0,
  'denied: search_counts_select_march_numbers, a moderator reads none');
select throws_ok($$ select public.admin_search_measures() $$, '42501', null,
  'and admin_search_measures() refuses the moderator');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.search_counts), 0, 'denied: a member reads none');

select pg_temp.sign_out();
select throws_ok($$ select count(*) from public.search_counts $$, '42501', null,
  'denied: a visitor can''t read the table at all');
reset role;

/* ---------- 3. Keeping them three years ---------- */

insert into public.search_counts (counted_on, result_size, searches)
values ((select day from today) - interval '4 years', 'many', 7);
select is(public.purge_old_search_counts(), 1, 'totals older than three years are deleted');
select is((select count(*)::integer from public.search_counts where counted_on = (select day from today)), 2,
  'and today''s totals stay');

select * from finish();
rollback;
