-- Database test: the sitemap's ready-made copy and its files (bug fix SITEMAP-1, 28 Nov 2026).
-- Covers: the hourly rebuild copies every address sitemap_entries() lists; the index names one
-- file per sitemap_page_size() addresses, so the list is never cut at 1,000 rows or 50,000
-- addresses; a file holds its own range and a page past the end is empty; robots.txt gets each
-- classic once; visitors read the copy only through the functions (allowed) and never the table
-- or the rebuild (denied); staff with the settings area may read the table (allowed), a member
-- may not (denied); the rebuild is scheduled every hour.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

-- 1. The rebuild copies exactly what sitemap_entries() lists.
select is(public.refresh_sitemap_rows()::bigint, (select count(*) from public.sitemap_entries()),
  'the hourly rebuild copies every address the sitemap rules list');

-- A big site for the rest of the test: 25,000 made-up addresses, two of them a classic's chapters.
delete from public.sitemap_rows where true;
insert into public.sitemap_rows (position, path, changed_on)
select number, '/s/story-' || number, date '2026-11-01' + (number % 20)
from generate_series(1, 25000) as number;
update public.sitemap_rows set path = '/s/amintiri/ab12' where position = 2;
update public.sitemap_rows set path = '/s/amintiri/cd34' where position = 3;

-- 2 to 6. The index and the files.
select is(jsonb_array_length(public.sitemap_files()), 3,
  '25,000 addresses make three files of 10,000, none cut short');
select is(public.sitemap_files() -> 0 ->> 'changed_on', '2026-11-20',
  'each file carries the newest change of its addresses');
select is(jsonb_array_length(public.sitemap_file(3)), 5000, 'the last file holds the rest');
select is(public.sitemap_file(2) -> 0 ->> 'path', '/s/story-10001',
  'the second file starts where the first ended');
select is(public.sitemap_file(4), '[]'::jsonb, 'a page past the end is empty');

-- 7. robots.txt gets each classic once.
select is(public.sitemap_classic_slugs(), '["amintiri"]'::jsonb,
  'each classic whose chapters are listed is named once');

-- 8 to 10. Visitors: the functions (allowed), never the table or the rebuild (denied).
set local role anon;
select is(jsonb_array_length(public.sitemap_files()), 3, 'a visitor may read the index');
select throws_ok($$ select count(*) from public.sitemap_rows $$, '42501', null,
  'a visitor may not read the table itself');
reset role;
select ok(not has_function_privilege('anon', 'public.refresh_sitemap_rows()', 'execute')
    and not has_function_privilege('authenticated', 'public.refresh_sitemap_rows()', 'execute'),
  'nobody but the hourly job may rebuild the copy');

-- 11 and 12. Staff with the settings area read the table (allowed); a member reads none (denied).
create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated',
    'amr', json_build_array(json_build_object('method', 'password', 'timestamp', extract(epoch from now())::bigint))
  )::text, true);
$$;
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000009');
set local role authenticated;
select ok((select count(*) from public.sitemap_rows) = 25000, 'allowed: sitemap_rows_select_staff: an admin may read the copy');
reset role;
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000001');
set local role authenticated;
select is((select count(*) from public.sitemap_rows), 0::bigint, 'denied: sitemap_rows_select_staff: a member sees none of it');
reset role;

-- 13. The copy is rebuilt every hour.
select ok(exists (select 1 from cron.job where jobname = 'refresh-sitemap-rows'),
  'the copy is rebuilt every hour by pg_cron');

select * from finish();
rollback;
