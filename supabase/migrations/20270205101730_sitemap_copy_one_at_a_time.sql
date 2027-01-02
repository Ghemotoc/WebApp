-- Migration: the sitemap copy is rebuilt by one run at a time (SITEMAP-1).
-- What it does: refresh_sitemap_rows() empties the table and fills it again. When two runs met (the
--   hourly job and a release, or the job and a browser test), both wanted to write the same numbers,
--   and the second one failed. Now the second run waits until the first is done.
-- Nothing else changes: the same addresses in the same order.
-- Tested in: supabase/tests/database/783-sitemap-one-at-a-time.test.sql.

/**
 * refresh_sitemap_rows: rebuilds the sitemap copy (public.sitemap_rows) from sitemap_entries().
 *
 * Inputs: none. Returns: how many addresses the copy holds now. Errors: none of its own.
 * Who calls it: pg_cron every hour, and a migration that changes which pages may be found.
 */
create or replace function public.refresh_sitemap_rows() returns integer
language plpgsql security definer set search_path = '' as $$
declare
  address_count integer;
begin
  -- Step 1: one run at a time. The lock goes by itself at the end of the transaction.
  perform pg_advisory_xact_lock(hashtext('refresh_sitemap_rows'));
  -- Step 2: drop the old copy (inside this transaction; readers still see it until commit).
  delete from public.sitemap_rows where true;
  -- Step 3: number the addresses by path, so a book's chapters sit side by side in one file.
  insert into public.sitemap_rows (position, path, changed_on)
  select row_number() over (order by entries.path), entries.path, entries.changed_on
  from public.sitemap_entries() as entries;
  get diagnostics address_count = row_count;
  return address_count;
end;
$$;
