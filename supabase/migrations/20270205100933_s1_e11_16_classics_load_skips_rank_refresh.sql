-- s1_e11_16_classics_load_skips_rank_refresh: lets the classics loader switch off the writer-rank
-- refresh for one transaction, and work the classics account's rank out once at the end instead.
--
-- Story: S1-E11-16 (Classics). Who calls it: the classics loader (scripts/classics/load-classic.sql,
--   run part by part by Actions › "Load classics"), which sets ghemotoc.skip_writer_rank for its
--   own transaction.
-- Why: chapters_refresh_writer_rank (S1-E8-09) runs refresh_writer_rank() after every chapter is
--   added or published. That function counts every published chapter the writer has. For a member
--   that is a handful of rows; for the classics account it is every chapter of several thousand
--   books, counted twice for each chapter loaded (once when it is added, once when it goes live).
--   Loading a 300-chapter book therefore re-counted the whole library about 600 times, so a single
--   load part took up to half an hour and a load run finished only about 40 parts in six hours
--   (4 Dec 2026). With the refresh skipped during the load, a part takes about the time its own
--   chapters need, and the rank is worked out once per part.
-- Who may skip it: only a session that did not come in through the API. Members and staff reach
--   the database through PostgREST, whose session user is "authenticator", so setting the switch
--   from the app does nothing; the loader connects as the database owner.
-- Personal data: none.

/**
 * chapters_refresh_writer_rank: trigger on public.chapters that works the writer's rank out again
 * when a chapter is added, published, changed in length or deleted (S1-E8-09).
 *
 * Inputs: the changed chapter row (new, or old for a delete).
 * Returns: null (an AFTER trigger).
 * Skips the work when the transaction set ghemotoc.skip_writer_rank = 'on' and the session did not
 *   come through the API (the classics bulk load, S1-E11-16); that caller refreshes the rank itself
 *   once at the end. Errors: none of its own; refresh_writer_rank's errors pass through.
 */
create or replace function public.chapters_refresh_writer_rank() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- Step 1: the classics bulk load asked to skip the refresh for its transaction (S1-E11-16).
  -- A session from the API (members and staff) can't use the switch: its rank is always refreshed.
  if coalesce(current_setting('ghemotoc.skip_writer_rank', true), '') = 'on'
     and session_user not in ('authenticator', 'anon', 'authenticated', 'service_role') then
    return null;
  end if;
  -- Step 2: everyone else, as before: the writer's rank is worked out again (S1-E8-09).
  if tg_op = 'DELETE' then
    perform public.refresh_writer_rank(old.user_id);
  else
    perform public.refresh_writer_rank(new.user_id);
  end if;
  return null;
end;
$$;

comment on function public.chapters_refresh_writer_rank() is
  'Trigger: works out the writer''s rank again when a chapter is published, changed or deleted (S1-E8-09). The classics bulk load may skip it for its own transaction with ghemotoc.skip_writer_rank (S1-E11-16).';

revoke all on function public.chapters_refresh_writer_rank() from public;
