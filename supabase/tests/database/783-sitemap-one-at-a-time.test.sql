-- Database tests: the sitemap copy is rebuilt by one run at a time (SITEMAP-1).
-- What it proves: a run holds a lock until its transaction ends, so a second run waits for it, and two
-- runs after each other give the same copy. Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

select is((select count(*) from pg_locks where locktype = 'advisory' and pid = pg_backend_pid()), 0::bigint,
  'no lock before the run');
create temporary table first_run as select public.refresh_sitemap_rows() as addresses;
select is((select count(*) from pg_locks where locktype = 'advisory' and pid = pg_backend_pid() and granted),
  1::bigint, 'the run holds its lock until the transaction ends');
select is(public.refresh_sitemap_rows(), (select addresses from first_run), 'a second run gives the same copy');

select * from finish();
rollback;
