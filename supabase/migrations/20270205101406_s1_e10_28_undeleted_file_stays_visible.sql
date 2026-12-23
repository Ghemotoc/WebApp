/**
 * S1-E10-28: a suspected child sexual abuse image whose file could not be deleted stays visible to
 * staff until the file is gone (Nora, SAFETY, 23 Dec 2026).
 *
 * Why: since S1-E10-27 the page says so only until it is closed, and only the person who saved the
 * record may delete the file. The storage sweep is a fallback that may be off.
 * What it does:
 * - admin_undeleted_abuse_images() lists the records whose file is still in Storage, for Today and
 *   the case page: the case and its reference, never the picture, its file name or an address;
 * - admin_start_abuse_file_delete() lets any picture reviewer delete that one file for 10 minutes,
 *   and logs who asked before they can reach it;
 * - admin_log_abuse_file_deleted() logs who deleted it, once Storage no longer has it;
 * - admin_reject_abuse_image() says whether the account is closed now, whoever closed it.
 * Who calls it: server/abuse-image-file.ts and the moderation pages.
 */

/* ---------- 1. Which files are still there ---------- */

/**
 * abuse_image_is_cleared: whether staff took their decision about a recorded picture back.
 * Inputs: the picture. Returns: true when it was approved after all (an appeal, or a match a person
 * looked at), or when its removal was restored and no other hide or removal is in force.
 * A picture found by the picture check may have no removal at all, so a missing removal clears
 * nothing. The press ends the quick hide itself, and the removal it makes is then in force.
 * Internal: undeleted_abuse_images() and abuse_image_file_may_go(), so nobody is asked to delete a
 * picture that we said is fine (Nora, SAFETY, 23 Dec 2026).
 */
create function public.abuse_image_is_cleared(picture public.picture_checks)
returns boolean
language sql
stable
security definer
set search_path to ''
as $$
  select picture.status in ('passed', 'approved')
    or (not public.is_moderated_away('picture', picture.id)
        and exists (select 1 from public.moderated_items
                    where moderated_items.item_type = 'picture' and moderated_items.item_id = picture.id
                      and moderated_items.state = 'removed' and moderated_items.restored_at is not null));
$$;
revoke all on function public.abuse_image_is_cleared(public.picture_checks) from public, anon, authenticated;
comment on function public.abuse_image_is_cleared(public.picture_checks) is
  'Internal: whether the decision about a recorded picture was taken back (S1-E10-28).';

/**
 * undeleted_abuse_images: the records whose file is still in Storage and should not be.
 * A picture whose decision was taken back is left out (abuse_image_is_cleared()).
 * Returns: the record, its case, the account and where the file is.
 * Internal: the admin_* functions below check the permission.
 */
create function public.undeleted_abuse_images()
returns table (evidence_id uuid, case_id uuid, case_reference text, user_id uuid, bucket text, path text)
language sql
stable
security definer
set search_path to ''
as $$
  select evidence.id, evidence.case_id, evidence.case_reference, evidence.user_id, picture.bucket, picture.path
  from public.abuse_image_evidence as evidence
  join public.picture_checks as picture on picture.id = evidence.picture_id
  where exists (select 1 from storage.objects
                where objects.bucket_id = picture.bucket and objects.name = picture.path)
    and not public.abuse_image_is_cleared(picture)
  order by evidence.reported_at;
$$;
revoke all on function public.undeleted_abuse_images() from public, anon, authenticated;
comment on function public.undeleted_abuse_images() is
  'Internal: suspected abuse images whose file is still in Storage (S1-E10-28).';

/**
 * admin_undeleted_abuse_images: the same list for a picture reviewer, without where the file is.
 * Inputs: one case, or null for every one.
 * Returns: the record, the case, its reference and whether the caller may open the case page.
 * Errors: 42501 without the picture review permission.
 */
create function public.admin_undeleted_abuse_images(only_case_id uuid default null)
returns table (evidence_id uuid, case_id uuid, case_reference text, may_open_case boolean)
language plpgsql
stable
security definer
set search_path to ''
as $$
begin
  perform public.require_picture_reviewer();
  return query
    select files.evidence_id, files.case_id, files.case_reference,
      coalesce(public.may_see_case(cases.is_safeguarding), false)
    from public.undeleted_abuse_images() as files
    left join public.cases on cases.id = files.case_id
    where only_case_id is null or files.case_id = only_case_id;
end;
$$;
revoke all on function public.admin_undeleted_abuse_images(uuid) from public, anon;
grant execute on function public.admin_undeleted_abuse_images(uuid) to authenticated;
comment on function public.admin_undeleted_abuse_images(uuid) is
  'Picture reviewers: the suspected abuse images whose file is not deleted yet (S1-E10-28).';

/* ---------- 2. Any picture reviewer may delete it ---------- */

/**
 * admin_start_abuse_file_delete: a picture reviewer presses "Try again".
 * Inputs: the record. Returns: the bucket and path for the server, or null when the file is
 * gone or the decision was taken back.
 * It writes the audit log first; that line lets this person delete the file for 10 minutes.
 * Errors: 42501 without the picture review permission.
 * Called by handleAbuseImageFile() (server/abuse-image-file.ts).
 */
create function public.admin_start_abuse_file_delete(target_evidence_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $$
declare
  found record;
begin
  perform public.require_picture_reviewer();
  select * into found from public.undeleted_abuse_images() as files where files.evidence_id = target_evidence_id;
  if found.evidence_id is null then
    return null;
  end if;
  perform public.log_staff_action('safeguarding.abuse_file_delete_started', 'abuse_image_evidence',
    found.evidence_id::text, found.user_id);
  return jsonb_build_object('bucket', found.bucket, 'path', found.path);
end;
$$;
revoke all on function public.admin_start_abuse_file_delete(uuid) from public, anon;
grant execute on function public.admin_start_abuse_file_delete(uuid) to authenticated;
comment on function public.admin_start_abuse_file_delete(uuid) is
  'Picture reviewers: logs "Try again" and answers where the file is, so the server can delete it (S1-E10-28).';

/**
 * admin_log_abuse_file_deleted: writes who deleted the file, once Storage no longer has it.
 * Inputs: the record. Returns: true when the file is gone.
 * Only someone who started the delete is named, and once per record.
 * Errors: 42501 without the picture review permission.
 */
create function public.admin_log_abuse_file_deleted(target_evidence_id uuid)
returns boolean
language plpgsql
security definer
set search_path to ''
as $$
declare
  found public.abuse_image_evidence;
begin
  perform public.require_picture_reviewer();
  -- Step 1: the record, locked so two people at once write one line.
  select * into found from public.abuse_image_evidence where abuse_image_evidence.id = target_evidence_id for update;
  if found.id is null or exists (
      select 1 from public.picture_checks
      join storage.objects on objects.bucket_id = picture_checks.bucket and objects.name = picture_checks.path
      where picture_checks.id = found.picture_id) then
    return false;
  end if;
  -- Step 2: one line, by the person who pressed.
  if public.started_abuse_file_delete(found.id) and not exists (select 1 from public.audit_log
      where audit_log.action = 'safeguarding.abuse_file_deleted' and audit_log.target_id = found.id::text) then
    perform public.log_staff_action('safeguarding.abuse_file_deleted', 'abuse_image_evidence',
      found.id::text, found.user_id);
  end if;
  return true;
end;
$$;

/**
 * started_abuse_file_delete: whether the caller pressed "Try again" on this record in the last 10
 * minutes. Inputs: the record. Returns: true or false.
 * Internal: abuse_image_file_may_go() and admin_log_abuse_file_deleted().
 */
create function public.started_abuse_file_delete(target_evidence_id uuid)
returns boolean
language sql
stable
security definer
set search_path to ''
as $$
  select public.may_review_pictures() and exists (select 1 from public.audit_log
    where audit_log.user_id = (select auth.uid())
      and audit_log.action = 'safeguarding.abuse_file_delete_started'
      and audit_log.target_id = target_evidence_id::text
      and audit_log.created_at > now() - interval '10 minutes');
$$;
revoke all on function public.started_abuse_file_delete(uuid) from public, anon, authenticated;
comment on function public.started_abuse_file_delete(uuid) is
  'Internal: whether the caller pressed "Try again" on this file in the last 10 minutes (S1-E10-28).';
revoke all on function public.admin_log_abuse_file_deleted(uuid) from public, anon;
grant execute on function public.admin_log_abuse_file_deleted(uuid) to authenticated;
comment on function public.admin_log_abuse_file_deleted(uuid) is
  'Picture reviewers: logs who deleted a suspected abuse image''s file, once it is gone (S1-E10-28).';

/**
 * abuse_image_file_may_go: as in ADMIN-2e2b, plus any picture reviewer who pressed "Try again" in
 * the last 10 minutes. The Storage policies abuse_image_files_select_to_delete and
 * abuse_image_files_delete call it, so nobody reaches the file without a line in the audit log.
 */
create or replace function public.abuse_image_file_may_go(bucket text, path text)
returns boolean
language sql
stable
security definer
set search_path to ''
as $$
  select exists (
    select 1 from public.picture_checks
    join public.abuse_image_evidence on abuse_image_evidence.picture_id = picture_checks.id
    where picture_checks.bucket = abuse_image_file_may_go.bucket and picture_checks.path = abuse_image_file_may_go.path
      and (picture_checks.user_id = (select auth.uid())
           or (abuse_image_evidence.described_by_user_id = (select auth.uid())
               and public.is_picture_reviewer((select auth.uid())))
           or (public.started_abuse_file_delete(abuse_image_evidence.id)
               and not public.abuse_image_is_cleared(picture_checks))));
$$;
comment on function public.abuse_image_file_may_go(text, text) is
  'True for the uploader, the rejecting picture reviewer or a reviewer who just pressed "Try again", when the file is a suspected abuse image whose evidence is kept (ADMIN-2e2b, S1-E10-28).';

/* ---------- 3. The answer says whether the account is closed now ---------- */

CREATE OR REPLACE FUNCTION public.admin_reject_abuse_image(target_case_id uuid, police_description text, picture_message text, account_message text, note_text text, hash_payload text DEFAULT NULL::text, hash_signature text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  target public.cases := public.abuse_image_case(target_case_id);
  picture public.picture_checks;
  earlier_status public.picture_status;
begin
  -- Step 1: the words for the police, for the person and for the log.
  if btrim(coalesce(police_description, '')) = '' or char_length(police_description) > 500 then
    raise exception 'Describe the image for the police.' using errcode = 'check_violation',
      hint = 'police_description_missing';
  end if;
  if btrim(coalesce(picture_message, '')) = '' or btrim(coalesce(account_message, '')) = ''
     or btrim(coalesce(note_text, '')) = '' or char_length(picture_message) > 4000
     or char_length(account_message) > 4000 then
    raise exception 'Write the messages and the note.' using errcode = 'check_violation';
  end if;
  -- Step 2: the file's hash. While the picture check is off nothing kept it at upload, so the server
  -- reads the file now; without a hash there is no record, and the file must not go.
  select * into picture from public.picture_checks where picture_checks.id = target.item_id for update;
  earlier_status := picture.status;
  if picture.file_sha256 is null then
    update public.picture_checks
      set file_sha256 = public.signed_abuse_image_hash(picture.id, hash_payload, hash_signature)
      where picture_checks.id = picture.id
      returning * into picture;
  end if;
  if picture.file_sha256 is null then
    raise exception 'The file could not be read, so there is no record yet.' using errcode = 'check_violation',
      hint = 'file_hash_missing';
  end if;
  -- Step 3: to safeguarding, and the notice waits; before the decision, so its trigger tells the
  -- reporters and leaves the uploader out.
  update public.cases set is_safeguarding = true where cases.id = target.id returning * into target;
  perform public.hold_abuse_image_notice(target, picture_message, null);
  -- Step 4: the quick hide gives way to the removal, which the case decides.
  update public.moderated_items
    set restored_at = now(), restored_by_user_id = (select auth.uid()), restore_reason = 'Replaced by the removal.'
    where moderated_items.item_type = 'picture' and moderated_items.item_id = target.item_id
      and moderated_items.restored_at is null;
  perform public.decide_case(target, 'remove', note_text, null, null, false);
  perform public.log_staff_action('picture.rejected', 'picture_checks', picture.id::text, target.user_id,
    note_text, jsonb_build_object('status', earlier_status),
    jsonb_build_object('status', 'removed', 'reason', 'sexual_image_of_minor'));
  -- Step 5: the evidence, after which the file goes, and the account closes at once.
  perform public.record_abuse_image_evidence(picture, target, 'moderator', police_description, (select auth.uid()));
  perform public.close_account_for_abuse_image(target, note_text, account_message);
  -- Step 6: a case whose police report was already logged has nothing to wait for.
  perform public.release_abuse_image_notice(target.id);
  -- Read after the press: true for an account closed before too, false when this person has no right
  -- to close accounts, so the page never says "closed" about an open account (S1-E10-28).
  return jsonb_build_object('accountClosed', (public.active_sanction(target.user_id, 'ban')).id is not null,
    'uploaderIsStaff', exists (select 1 from public.staff_roles where staff_roles.user_id = target.user_id));
end;
$$;
