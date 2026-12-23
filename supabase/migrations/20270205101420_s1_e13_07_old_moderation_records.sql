/*
 * S1-E13-07: closed reports, cases and data requests go after 3 years (PRIVACY thread, 23 Dec 2026).
 *
 * Why: the Privacy notice says that reports and moderation decisions stay 3 years after the case
 * closes, and no job deleted them (GDPR art. 5(1)(e), storage limitation).
 *
 * What it does, every night, in run_retention_jobs() (S1-E13-04):
 * 1. A case goes 3 years after its decision, or after the decision on its appeal if that is later; 5
 *    years for a sexual image of a child. Its reports, decisions, statements of reasons, appeals,
 *    referrals, ended warnings and suspensions, and the words staff cut out of a chapter go with it.
 * 2. A case stays while something needs it: an open appeal, an authority's order, evidence about a
 *    suspected abuse image, a notice that hasn't left, or a ban or suspension that still runs.
 * 3. A picture that a moderator removed goes with its case: the row here, the file by the nightly
 *    Storage sweep, which takes every file without a row (S1-E13-09).
 * 4. What has no case (a report, a warning, a removed passage, a removed picture) goes by its own
 *    date. A reading list that was deleted while a case held it goes once the case is gone.
 * 5. A data request goes 3 years after it was closed.
 *
 * What a moderator hid or removed stays hidden while the member's account keeps it: only the link to
 * the case and the note go. Deleting the case never brings content back.
 *
 * What it changes: two settings; replaced: delete_moderation_case() (S1-E13-12) and
 * run_retention_jobs(); new: the functions below. Nothing on the site is 3 years old before October 2029.
 * Test: supabase/tests/database/613-old-moderation-records.test.sql.
 */

/* ---------- 1. How long ---------- */

insert into public.settings (key, value, is_public, description) values
  ('moderation_records_keep_years', '3', false,
   'How many years a report, a case, its decisions and its appeals are kept after the case closes, as the Privacy notice says (S1-E13-07). A case about a sexual image of a child follows banned_child_image_keep_years.'),
  ('data_requests_keep_years', '3', false,
   'How many years a data request is kept after it is closed, as proof that it was answered in time (S1-E13-07).')
on conflict (key) do nothing;

/**
 * case_record_ends_at: the day a decided case has been kept long enough.
 *
 * Input: the case's ID. Returns: 3 years after its decision or the last decision on an appeal, 5 years for a
 * sexual image of a child; null while the case is open. Internal: purge_old_cases().
 */
create function public.case_record_ends_at(target_case_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(cases.decided_at, (
      select max(appeals.decided_at) from public.appeals
      join public.statements_of_reasons as statements on statements.id = appeals.statement_id
      where statements.case_id = cases.id))
    + make_interval(years => case
        when exists (select 1 from public.child_image_cases_of(cases.user_id) as child_cases
                     where child_cases.id = cases.id)
          then public.keep_setting('banned_child_image_keep_years', 5)
        else public.keep_setting('moderation_records_keep_years', 3) end)
  from public.cases where cases.id = target_case_id;
$$;

/**
 * case_is_still_needed: whether something that still runs needs this case, whatever its age.
 *
 * Input: the case's ID. Returns: true for an authority's order in time, an open appeal, evidence about a
 * suspected abuse image (it has its own 5 years and legal hold), a notice that hasn't left, and a ban or
 * suspension that still runs. A ban's case goes with the ban (S1-E13-12). Internal: purge_old_cases().
 */
create function public.case_is_still_needed(target_case_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.cases
                 where cases.id = target_case_id and cases.preserve_until > now())
    or exists (select 1 from public.appeals
               join public.statements_of_reasons as statements on statements.id = appeals.statement_id
               where statements.case_id = target_case_id and appeals.status = 'open')
    or exists (select 1 from public.abuse_image_evidence
               where abuse_image_evidence.case_id = target_case_id)
    or exists (select 1 from public.abuse_image_notices
               where abuse_image_notices.case_id = target_case_id and abuse_image_notices.sent_at is null)
    or exists (select 1 from public.sanctions
               where sanctions.lifted_at is null and (sanctions.kind = 'ban' or sanctions.ends_at > now())
                 and (sanctions.case_id = target_case_id
                      or sanctions.id in (select statements.sanction_id from public.statements_of_reasons as statements
                                          where statements.case_id = target_case_id)));
$$;

/* ---------- 2. What goes with a case ---------- */

/**
 * delete_moderation_case: deletes a case and everything written about it (S1-E13-12; replaced here).
 *
 * New: whatever a moderator hid or removed stays hidden while it exists, of every kind. Before, only
 * threads, posts and comments did, because the function served deleted accounts only; the account of an
 * old case is usually still open, so its story would have come back.
 * Input: the case's ID, or null (nothing happens). Returns: nothing. Internal: delete_ended_ban_records()
 * and purge_old_cases().
 */
create or replace function public.delete_moderation_case(target_case_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: what has a life of its own loses only the link to the case.
  update public.public_notices set case_id = null where public_notices.case_id = target_case_id;
  update public.picture_checks set case_id = null where picture_checks.case_id = target_case_id;
  update public.sanctions set case_id = null where sanctions.case_id = target_case_id;
  -- reportable_item_summary() answers "(gone)" for an item that no longer exists.
  update public.moderated_items set case_id = null, note = 'The case is deleted.'
  where moderated_items.case_id = target_case_id and moderated_items.restored_at is null
    and public.reportable_item_summary(moderated_items.item_type, moderated_items.item_id) <> '(gone)'
    and not (moderated_items.item_type = 'profile' and exists (
      select 1 from public.profiles
      where profiles.id = moderated_items.item_id and profiles.deleted_at is not null));
  -- Step 2: the rows that exist only because of the case, children before parents.
  delete from public.moderated_items where moderated_items.case_id = target_case_id;
  delete from public.copied_work_notes where copied_work_notes.case_id = target_case_id;
  delete from public.on_call_alerts where on_call_alerts.case_id = target_case_id;
  delete from public.report_detail_requests where report_detail_requests.case_id = target_case_id;
  delete from public.reports where reports.case_id = target_case_id;
  delete from public.case_actions where case_actions.case_id = target_case_id;
  -- The writer's own words that staff removed: deleting the case would only empty the link (PRIVACY thread, 23 Dec 2026).
  delete from public.removed_passages where removed_passages.case_id = target_case_id;
  -- Step 3: the case; its statements, their appeals, its links and referrals go with it.
  delete from public.cases where cases.id = target_case_id;
end;
$$;

/**
 * delete_removed_pictures: deletes the rows of pictures that a moderator removed.
 *
 * The file goes by the Storage sweep, so only the buckets the sweep reads count; our own pictures
 * (landing pages, sponsors, the logo) are no member's data. A picture that another case, an order or
 * evidence still needs stays.
 * Input: the case that is about to go, or null for pictures removed without a case, which count from
 * their last change. Returns: how many rows went. Internal: purge_old_cases(), purge_records_without_case().
 */
create function public.delete_removed_pictures(ending_case_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted_count integer;
begin
  delete from public.picture_checks as pictures
  where pictures.status = 'removed'
    and pictures.bucket in ('covers', 'avatars', 'chapter-images', 'atlas-images',
                            'quote-card-pictures', 'signature-pictures', 'space-banners')
    and case when ending_case_id is null
          then pictures.case_id is null
            and pictures.updated_at < now() - make_interval(years => public.keep_setting('moderation_records_keep_years', 3))
          else pictures.case_id = ending_case_id
            or pictures.id = (select cases.item_id from public.cases
                              where cases.id = ending_case_id and cases.item_type = 'picture') end
    and coalesce(pictures.preserve_until, '-infinity'::timestamptz) <= now()
    and not exists (select 1 from public.abuse_image_evidence
                    where abuse_image_evidence.picture_id = pictures.id)
    and not exists (select 1 from public.cases
                    where cases.id is distinct from ending_case_id
                      and (cases.id = pictures.case_id
                           or (cases.item_type = 'picture' and cases.item_id = pictures.id)));
  get diagnostics deleted_count = row_count;
  return deleted_count;
end;
$$;

/**
 * purge_old_cases: deletes every case that has been kept long enough and that nothing needs any more.
 *
 * Returns: how many cases went. Internal: purge_old_moderation_records().
 */
create function public.purge_old_cases()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  old_case public.cases;
  ended_sanctions uuid[];
  deleted_count integer := 0;
begin
  for old_case in
    select cases.* from public.cases
    where cases.status = 'decided'
      and public.case_record_ends_at(cases.id) <= now()
      and not public.case_is_still_needed(cases.id)
    order by cases.decided_at
    for update skip locked
  loop
    -- Step 1: the pictures it removed, and which warnings and suspensions belong to it.
    perform public.delete_removed_pictures(old_case.id);
    select coalesce(array_agg(sanctions.id), '{}') into ended_sanctions
    from public.sanctions where sanctions.case_id = old_case.id;
    -- Step 2: the case with everything written about it.
    perform public.delete_moderation_case(old_case.id);
    -- Step 3: its sanctions, which have all ended; a lifted ban can still have its scrambled address.
    delete from public.banned_email_hashes where banned_email_hashes.sanction_id = any (ended_sanctions);
    delete from public.sanctions where sanctions.id = any (ended_sanctions);
    deleted_count := deleted_count + 1;
  end loop;
  return deleted_count;
end;
$$;

/* ---------- 3. What has no case ---------- */

/**
 * purge_old_sanctions: deletes warnings, suspensions and lifted bans that staff gave without a case.
 *
 * They count from the day they began, ended or were lifted, or from the decision on an appeal, whichever
 * is last. Their statements of reasons and appeals go with them. One with an open appeal, or that still
 * runs, stays. A statement with neither a case nor a sanction counts from the day it was sent.
 * Returns: how many sanctions and statements went. Internal: purge_records_without_case().
 */
create function public.purge_old_sanctions()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  cutoff timestamptz := now() - make_interval(years => public.keep_setting('moderation_records_keep_years', 3));
  old_ids uuid[];
  statements_gone integer;
begin
  -- Step 1: the sanctions that ended before the cutoff.
  select coalesce(array_agg(sanctions.id), '{}') into old_ids
  from public.sanctions
  where sanctions.case_id is null
    and (sanctions.kind <> 'ban' or sanctions.lifted_at is not null)
    and greatest(sanctions.starts_at, sanctions.ends_at, sanctions.lifted_at) < cutoff
    and not exists (select 1 from public.statements_of_reasons as statements
                    left join public.appeals on appeals.statement_id = statements.id
                    where statements.sanction_id = sanctions.id
                      and (statements.case_id is not null or appeals.status = 'open' or appeals.decided_at >= cutoff));
  delete from public.banned_email_hashes where banned_email_hashes.sanction_id = any (old_ids);
  delete from public.sanctions where sanctions.id = any (old_ids);
  -- Step 2: the statements that belong to nothing.
  delete from public.statements_of_reasons as statements
  where statements.case_id is null and statements.sanction_id is null and statements.issued_at < cutoff
    and not exists (select 1 from public.appeals
                    where appeals.statement_id = statements.id
                      and (appeals.status = 'open' or appeals.decided_at >= cutoff));
  get diagnostics statements_gone = row_count;
  return cardinality(old_ids) + statements_gone;
end;
$$;

/**
 * purge_records_without_case: deletes the old moderation records that no case takes along.
 *
 * Returns: how many rows went. Internal: purge_old_moderation_records(), after purge_old_cases(), so a
 * reading list whose case has just gone is found in the same night.
 */
create function public.purge_records_without_case()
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
  return deleted_count + step_count;
end;
$$;

/* ---------- 4. The two nightly jobs ---------- */

/**
 * purge_old_moderation_records: the clean-up of reports, cases and what belongs to them.
 *
 * Returns: how many cases and loose records went. Called by run_retention_jobs().
 */
create function public.purge_old_moderation_records()
returns integer
language sql
volatile
security definer
set search_path = ''
as $$
  select public.purge_old_cases() + public.purge_records_without_case();
$$;

/**
 * purge_old_data_requests: deletes data requests closed longer ago than data_requests_keep_years.
 *
 * One that a planned deletion of an account still points at stays until that deletion is done. The list
 * of files that were sent goes with it (exports); the files themselves went long before.
 * Returns: how many requests went. Called by run_retention_jobs().
 */
create function public.purge_old_data_requests()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted_count integer;
begin
  delete from public.data_requests
  where data_requests.state = 'closed'
    and data_requests.closed_at < now() - make_interval(years => public.keep_setting('data_requests_keep_years', 3))
    and not exists (select 1 from public.account_deletions
                    where account_deletions.data_request_id = data_requests.id
                      and account_deletions.completed_at is null and account_deletions.cancelled_at is null);
  get diagnostics deleted_count = row_count;
  return deleted_count;
end;
$$;

/**
 * run_retention_jobs: every retention clean-up, one after the other (S1-E13-04; replaced here).
 *
 * New: purge_old_moderation_records, after the abuse image evidence, because a case waits for its
 * evidence; and purge_old_data_requests.
 * Returns: how many rows went in all; each clean-up writes one line in retention_runs. Called by the
 * pg_cron job run-retention-jobs, 03:47 every night.
 */
create or replace function public.run_retention_jobs()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  job_name text;
  removed_count integer;
  total_removed integer := 0;
begin
  -- Accounts first, so their exports and pictures are caught by the purges after them.
  foreach job_name in array array[
    'purge_unconfirmed_accounts', 'purge_expired_exports', 'purge_deleted_pictures',
    'purge_old_staff_records', 'purge_old_audit_log', 'fold_old_daily_totals',
    'purge_abuse_image_evidence', 'purge_old_moderation_records', 'purge_old_data_requests',
    'blank_old_scrambled_ips', 'purge_old_reading_minutes', 'purge_class_points',
    'purge_old_staff_recent_records']
  loop
    execute format('select public.%I()', job_name) into removed_count;
    perform public.record_retention_run(job_name, removed_count);
    total_removed := total_removed + removed_count;
  end loop;
  return total_removed;
end;
$$;

/* ---------- 5. Comments and rights: the nightly job only ---------- */

comment on function public.case_record_ends_at(uuid) is 'Internal: when a decided case has been kept long enough (S1-E13-07).';
comment on function public.case_is_still_needed(uuid) is 'Internal: whether an appeal, an order, evidence, a notice or a running sanction needs a case (S1-E13-07).';
comment on function public.delete_moderation_case(uuid) is 'Internal: deletes a case and everything written about it; what it hid stays hidden (S1-E13-12, S1-E13-07).';
comment on function public.delete_removed_pictures(uuid) is 'Internal: deletes the rows of pictures a moderator removed, with their case (S1-E13-07).';
comment on function public.purge_old_cases() is 'Internal: deletes cases kept long enough that nothing needs (S1-E13-07).';
comment on function public.purge_old_sanctions() is 'Internal: deletes ended sanctions and statements that have no case (S1-E13-07).';
comment on function public.purge_records_without_case() is 'Internal: deletes old moderation records that no case takes along (S1-E13-07).';
comment on function public.purge_old_moderation_records() is 'Job: deletes reports, cases and their records moderation_records_keep_years (3) after the case closes (S1-E13-07).';
comment on function public.purge_old_data_requests() is 'Job: deletes data requests data_requests_keep_years (3) after they were closed (S1-E13-07).';

revoke execute on function public.case_record_ends_at(uuid) from public, anon, authenticated;
revoke execute on function public.case_is_still_needed(uuid) from public, anon, authenticated;
revoke execute on function public.delete_removed_pictures(uuid) from public, anon, authenticated;
revoke execute on function public.purge_old_cases() from public, anon, authenticated;
revoke execute on function public.purge_old_sanctions() from public, anon, authenticated;
revoke execute on function public.purge_records_without_case() from public, anon, authenticated;
revoke execute on function public.purge_old_moderation_records() from public, anon, authenticated;
revoke execute on function public.purge_old_data_requests() from public, anon, authenticated;
