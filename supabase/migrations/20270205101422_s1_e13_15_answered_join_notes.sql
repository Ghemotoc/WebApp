/*
 * S1-E13-15: the note with a request to join a space goes once the request is answered
 * (PRIVACY thread, 23 Dec 2026).
 *
 * Why: the note only helps the space's owner decide. After the answer nobody needs it, and it stayed
 * until the account was deleted (GDPR art. 5(1)(c), data minimisation, and 5(1)(e), storage limitation).
 *
 * What it does:
 * 1. A request ends when its row in space_members stops waiting: a yes, a no, a withdrawal, a block.
 *    A trigger on that row deletes the note, so every way to end a request is covered, also later ones.
 * 2. A note that somebody reported stays with its case: it is only marked deleted, so nobody new can
 *    report or read it on the space's page. The nightly clean-up deletes it once the case is gone, 3
 *    years after the case closed (S1-E13-07), as it does with reading lists.
 *
 * What it doesn't do: notes whose request was answered before this migration stay (the founder decides).
 * What it changes: one trigger with its function; replaced: purge_records_without_case() (S1-E13-07).
 * Test: supabase/tests/database/641-answered-join-notes.test.sql.
 */

/* ---------- 1. The note goes with the answer ---------- */

/**
 * forget_answered_join_note: deletes the note of a request that no longer waits for an answer.
 *
 * Trigger on space_members, after a request (status 'pending') is approved or its row is deleted.
 * A note that a case is about is marked deleted instead; purge_records_without_case() deletes it later.
 * Returns: nothing that Postgres uses (an AFTER trigger).
 */
create function public.forget_answered_join_note()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: a note that somebody reported stays for its case, out of sight.
  update public.space_join_notes set deleted_at = now()
  where space_join_notes.space_id = old.space_id and space_join_notes.user_id = old.user_id
    and space_join_notes.deleted_at is null
    and exists (select 1 from public.cases
                where cases.item_type = 'space_join_note' and cases.item_id = space_join_notes.id);
  -- Step 2: every other note goes for good.
  delete from public.space_join_notes
  where space_join_notes.space_id = old.space_id and space_join_notes.user_id = old.user_id
    and space_join_notes.deleted_at is null;
  return null;
end;
$$;
comment on function public.forget_answered_join_note() is 'Trigger: deletes the note of a request to join a space once it is answered or withdrawn; a reported note stays with its case (S1-E13-15).';
revoke execute on function public.forget_answered_join_note() from public, anon, authenticated;

create trigger space_members_forget_note_after_yes
  after update of status on public.space_members
  for each row when (old.status = 'pending' and new.status <> 'pending')
  execute function public.forget_answered_join_note();

create trigger space_members_forget_note_after_end
  after delete on public.space_members
  for each row when (old.status = 'pending')
  execute function public.forget_answered_join_note();

/* ---------- 2. A reported note goes with its case ---------- */

/**
 * purge_records_without_case: deletes the old moderation records that no case takes along
 * (S1-E13-07; step 5 is new).
 *
 * Returns: how many rows went. Internal: purge_old_moderation_records(), after purge_old_cases(), so a
 * reading list or a note whose case has just gone is found in the same night.
 */
create or replace function public.purge_records_without_case()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  cutoff timestamptz := now() - make_interval(years => public.keep_setting('moderation_records_keep_years', 3));
  step_count integer;
  deleted_count integer;
begin
  -- Step 1: sanctions and statements, and pictures removed without a case.
  deleted_count := public.purge_old_sanctions() + public.delete_removed_pictures(null);
  -- Step 2: closed reports that never joined a case, after the questions about them.
  delete from public.report_detail_requests where report_detail_requests.report_id in (
    select reports.id from public.reports where reports.case_id is null and reports.closed_at < cutoff);
  delete from public.reports where reports.case_id is null and reports.closed_at < cutoff;
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 3: the words staff cut out of a chapter without a case.
  delete from public.removed_passages
  where removed_passages.case_id is null and removed_passages.created_at < cutoff;
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 4: reading lists their owner deleted while a case held them, once no case is about them.
  delete from public.reading_lists
  where reading_lists.deleted_at is not null
    and not exists (select 1 from public.cases
                    where cases.item_type = 'reading_list' and cases.item_id = reading_lists.id);
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 5: notes to join a space that stayed only for their case, once no case is about them.
  delete from public.space_join_notes
  where space_join_notes.deleted_at is not null
    and not exists (select 1 from public.cases
                    where cases.item_type = 'space_join_note' and cases.item_id = space_join_notes.id);
  get diagnostics step_count = row_count;
  return deleted_count + step_count;
end;
$$;
