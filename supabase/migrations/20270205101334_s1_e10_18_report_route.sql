-- S1-E10-18 and S1-E10-20, REPORT-1: a report about a picture reaches a person who can act, and a
-- picture that may show a child is handled in the right order (Nora, SAFETY, brief of 22 Dec 2026
-- with the additions of 23 Dec 2026; Robert, 18 Dec 2026, PICTURES-LIVE: "We only work with
-- reports"; DSA arts 16 to 18).
--
-- Why: with no picture check, a report is the only thing that brings a bad picture to staff. The
-- red "Sexual image of a minor" button only worked for pictures the check had held, the uploader
-- was told before the police were, and reported pictures were missing from the numbers.
--
-- S1-E10-18, a suspected abuse image, in this order:
--   admin_hide_abuse_image()     hides the picture at once, in its own saved step
--   admin_reject_abuse_image()   keeps the record with the file's hash, closes the account, and puts
--                                the notice to the uploader in abuse_image_notices, not sent yet
--   admin_log_referral()         logs the police report, after which the notice leaves
--   release_abuse_image_notice() sends the notice: on the police report, or after 24 hours
--   admin_hold_abuse_image_notice()  waits longer, only on a recorded request from the police
-- S1-E10-20, the report route:
--   report_item()                a second report with another reason or new words is saved; a pause
--                                on reporting never stops a report about danger
--   attach_report_to_case()      a graver reason shows first, also on a picture
--   staff_dashboard(), today_moderation_items()  count and list reported pictures, public notices
--                                nobody matched yet and missing police reports
--   staff_permission_gaps()      the permissions nobody holds, for the Roles page
--   reportable_pictures()        the uploaded pictures on a story, profile, space or forum post, so
--                                the report dialog can offer "The picture"
--
-- Who calls it: server/abuse-image.ts (hide, then record), the case page, Pictures to check, Staff >
-- Today, Roles and the report dialog. Never kept: the picture, a thumbnail or a copy of it.

/* ---------- 1. The notice that waits ---------- */

create table public.abuse_image_notices (
  id uuid primary key default gen_random_uuid(),
  -- The uploader, whom the notice is for.
  user_id uuid not null references public.profiles (id) on delete cascade,
  case_id uuid not null unique references public.cases (id) on delete cascade,
  -- The words still waiting, in the person's language; emptied when they are sent, because the
  -- statement of reasons then holds them.
  picture_message text,
  account_message text,
  -- 24 hours after the press the notice leaves, police report or not (DSA art. 17).
  due_at timestamptz not null default now() + interval '24 hours',
  -- The police asked us to wait: who, under which reference and until which day (included).
  police_hold_until date,
  police_hold_name text,
  police_hold_reference text,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint abuse_image_notices_message_lengths check (
    char_length(coalesce(picture_message, '')) <= 4000 and char_length(coalesce(account_message, '')) <= 4000),
  constraint abuse_image_notices_waits_or_sent check (
    (sent_at is null) = (picture_message is not null or account_message is not null)),
  constraint abuse_image_notices_hold_fields_go_together check (
    (police_hold_until is null) = (police_hold_name is null)
    and (police_hold_until is null) = (police_hold_reference is null)),
  constraint abuse_image_notices_hold_lengths check (
    char_length(coalesce(police_hold_name, '')) <= 200 and char_length(coalesce(police_hold_reference, '')) <= 200)
);

comment on table public.abuse_image_notices is
  'kind: staff
What an uploader will be told about a suspected abuse image, waiting for the police report or 24 hours; the words are emptied once sent. Never shown to the uploader before that (S1-E10-18; DSA art. 17).';

alter table public.abuse_image_notices enable row level security;
revoke all on public.abuse_image_notices from public, anon, authenticated;
grant select on public.abuse_image_notices to authenticated;

/**
 * abuse_image_notices_select_safeguarding: only staff with the safeguarding permission read a waiting
 * notice. The uploader can't, because reading it would tell them before the police know (S1-E10-18).
 */
create policy abuse_image_notices_select_safeguarding
  on public.abuse_image_notices for select to authenticated
  using ((select public.staff_may('safeguarding', 'view')));

create index abuse_image_notices_waiting_idx on public.abuse_image_notices (due_at) where sent_at is null;
create index abuse_image_notices_user_id_idx on public.abuse_image_notices (user_id);

create trigger abuse_image_notices_set_updated_at before update on public.abuse_image_notices
  for each row execute function public.set_updated_at();
create trigger abuse_image_notices_refuse_user_id_change before update on public.abuse_image_notices
  for each row execute function public.refuse_user_id_change();

/**
 * hold_abuse_image_notice: puts words in the waiting notice of a case. Words already waiting stay
 * unless new ones replace them.
 *
 * Inputs: the case; the message about the picture and the one about the account, null to leave as is.
 * Internal: called by admin_reject_abuse_image() and close_account_for_abuse_image().
 */
create function public.hold_abuse_image_notice(found_case public.cases, picture_words text, account_words text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.abuse_image_notices (user_id, case_id, picture_message, account_message)
  values (found_case.user_id, found_case.id, nullif(btrim(picture_words), ''), nullif(btrim(account_words), ''))
  on conflict (case_id) do update set
    picture_message = coalesce(excluded.picture_message, abuse_image_notices.picture_message),
    account_message = coalesce(excluded.account_message, abuse_image_notices.account_message),
    -- A notice that already left starts a new wait for the new words.
    due_at = case when abuse_image_notices.sent_at is null then abuse_image_notices.due_at else excluded.due_at end,
    sent_at = null;
$$;
revoke all on function public.hold_abuse_image_notice(public.cases, text, text) from public, anon, authenticated;
comment on function public.hold_abuse_image_notice(public.cases, text, text) is
  'Internal: puts words in the notice that waits for the police report (S1-E10-18).';

-- "This is the police report" (Nora, SAFETY, 23 Dec 2026): only a referral with this tick lets the
-- uploader's notice leave and takes the case off Today. A helpline or another authority can be logged
-- first without telling the uploader anything. Referrals from before this story count as not the
-- police, because nobody was asked.
alter table public.safeguarding_referrals add column is_police_report boolean not null default false;
comment on column public.safeguarding_referrals.is_police_report is
  'True when the staff member ticked "This is the police report": it lets a waiting abuse image notice leave (S1-E10-18).';

/**
 * is_reported_to_police: whether a case has a referral ticked as the police report (S1-E10-18).
 * target_case_id: the case. Returns true or false; raises nothing.
 * Who calls it: release_abuse_image_notice(), admin_abuse_image_evidence() and
 * today_moderation_items(), so the three always agree. Only database functions may run it.
 */
create function public.is_reported_to_police(target_case_id uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (select 1 from public.safeguarding_referrals
                 where safeguarding_referrals.case_id = target_case_id
                   and safeguarding_referrals.is_police_report);
$$;
revoke all on function public.is_reported_to_police(uuid) from public, anon, authenticated;
comment on function public.is_reported_to_police(uuid) is
  'True when a referral on the case is ticked as the police report (S1-E10-18). For database functions only.';

/**
 * release_abuse_image_notice: sends a waiting notice when it may leave: the police report is logged or
 * 24 hours have passed, and no request from the police still holds it.
 *
 * Input: the case. Returns true when the notice left now.
 * What it writes: a statement of reasons for the picture and one for the account (DSA art. 17), one
 * notification each, and empties the waiting words.
 * Internal: called by admin_log_referral(), admin_reject_abuse_image(), admin_hold_abuse_image_notice(),
 * admin_close_account_for_abuse_image() and the job release-abuse-image-notices.
 */
create function public.release_abuse_image_notice(target_case_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  waiting public.abuse_image_notices;
  found_case public.cases;
  statement_id uuid;
begin
  -- Step 1: a notice that waits, locked so two callers never send it twice.
  select * into waiting from public.abuse_image_notices
    where abuse_image_notices.case_id = target_case_id and abuse_image_notices.sent_at is null for update;
  if waiting.id is null then
    return false;
  end if;
  -- Step 2: the police may ask us to wait; without that, their report or 24 hours lets it go.
  if waiting.police_hold_until >= (now() at time zone 'Europe/Bucharest')::date then
    return false;
  end if;
  if waiting.due_at > now() and not public.is_reported_to_police(target_case_id) then
    return false;
  end if;
  -- Step 3: the statement and its notification for the picture. Neither says the police were told.
  select * into found_case from public.cases where cases.id = target_case_id;
  if waiting.picture_message is not null then
    statement_id := public.issue_statement_of_reasons(waiting.user_id, 'remove', 'law', 'child_sexual_content',
      waiting.picture_message, jsonb_build_object('case_id', found_case.id, 'item_type', 'picture',
        'item_id', found_case.item_id, 'automated_detection', found_case.source = 'picture_check'));
    perform public.notify(waiting.user_id, 'moderation_decision', null,
      jsonb_build_object('case_id', found_case.id, 'decision', 'remove', 'statement_id', statement_id));
  end if;
  -- Step 4: the same for the closed account.
  if waiting.account_message is not null then
    statement_id := public.issue_statement_of_reasons(waiting.user_id, 'ban', 'law', 'child_sexual_content',
      waiting.account_message, jsonb_build_object('case_id', found_case.id, 'item_type', 'profile',
        'item_id', waiting.user_id, 'automated_detection', false));
    perform public.notify(waiting.user_id, 'moderation_decision', null,
      jsonb_build_object('case_id', found_case.id, 'decision', 'ban', 'statement_id', statement_id));
  end if;
  -- Step 5: sent; the words live in the statements now.
  update public.abuse_image_notices set picture_message = null, account_message = null, sent_at = now()
    where abuse_image_notices.id = waiting.id;
  return true;
end;
$$;
revoke all on function public.release_abuse_image_notice(uuid) from public, anon, authenticated;
comment on function public.release_abuse_image_notice(uuid) is
  'Internal: sends the notice about a suspected abuse image once the police report is logged or 24 hours passed, unless the police asked to wait (S1-E10-18).';

/**
 * release_due_abuse_image_notices: tries every waiting notice whose 24 hours have passed.
 *
 * Returns how many left. Called by the pg_cron job release-abuse-image-notices every ten minutes.
 */
create function public.release_due_abuse_image_notices()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  waiting_case_id uuid;
  sent_count integer := 0;
begin
  for waiting_case_id in
    select abuse_image_notices.case_id from public.abuse_image_notices
    where abuse_image_notices.sent_at is null and abuse_image_notices.due_at <= now()
  loop
    if public.release_abuse_image_notice(waiting_case_id) then
      sent_count := sent_count + 1;
    end if;
  end loop;
  return sent_count;
end;
$$;
revoke all on function public.release_due_abuse_image_notices() from public, anon, authenticated;
comment on function public.release_due_abuse_image_notices() is
  'Job: sends the abuse image notices whose 24 hours have passed (S1-E10-18).';

-- cron.schedule replaces a job of the same name, so running the migration twice is safe.
select cron.schedule('release-abuse-image-notices', '*/10 * * * *', 'select public.release_due_abuse_image_notices()');

/* ---------- 2. The press: hide, then record ---------- */

/**
 * abuse_image_case: the open picture case a caller may treat as a suspected abuse image, locked.
 *
 * A picture reviewer may; on a safeguarding case only one who holds the safeguarding permission too.
 * Errors: insufficient_privilege without the permissions; check_violation for any other case.
 * Internal: called by admin_hide_abuse_image() and admin_reject_abuse_image().
 */
create function public.abuse_image_case(target_case_id uuid)
returns public.cases
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  perform public.require_picture_reviewer();
  select * into target from public.cases where cases.id = target_case_id for update;
  if target.is_safeguarding and not public.staff_may('safeguarding', 'act') then
    raise exception 'Only safeguarding staff can decide this case.' using errcode = 'insufficient_privilege';
  end if;
  if target.id is null or target.item_type <> 'picture' or target.status <> 'open' then
    raise exception 'This isn''t a picture waiting for a decision.' using errcode = 'check_violation';
  end if;
  return target;
end;
$$;
revoke all on function public.abuse_image_case(uuid) from public, anon, authenticated;
comment on function public.abuse_image_case(uuid) is
  'Internal: the open picture case a picture reviewer (and, on a safeguarding case, safeguarding staff) may treat as a suspected abuse image (S1-E10-18).';

/**
 * admin_hide_abuse_image: step one of the press. Hides the picture from everyone at once, in a
 * transaction of its own, so it stays hidden whatever happens to the record that follows.
 *
 * Input: the case. Returns where the file is and whether its hash is already kept, for the server.
 * Pressing again is safe: a picture that is already hidden stays hidden.
 * Errors: as abuse_image_case().
 * Called by server/abuse-image.ts with the moderator's own sign-in.
 */
create function public.admin_hide_abuse_image(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases := public.abuse_image_case(target_case_id);
  picture public.picture_checks;
begin
  -- A space's own hide isn't enough: moderate_item() replaces it with the team's.
  if not exists (select 1 from public.moderated_items
                 where moderated_items.item_type = 'picture' and moderated_items.item_id = target.item_id
                   and moderated_items.restored_at is null and moderated_items.space_id is null) then
    perform public.moderate_item('picture', target.item_id, target.user_id, 'hidden', target.id,
      'Hidden at once: it may show someone under 18 in a sexual way.');
  end if;
  select * into picture from public.picture_checks where picture_checks.id = target.item_id;
  return jsonb_build_object('pictureId', picture.id, 'bucket', picture.bucket, 'path', picture.path,
    'hasHash', picture.file_sha256 is not null);
end;
$$;
revoke all on function public.admin_hide_abuse_image(uuid) from public, anon;
grant execute on function public.admin_hide_abuse_image(uuid) to authenticated;
comment on function public.admin_hide_abuse_image(uuid) is
  'Hides a picture that may show a child in a sexual way at once, before the record is written (S1-E10-18).';

/**
 * signed_abuse_image_hash: the file's SHA-256 from a payload our own server signed for this picture.
 *
 * The payload is JSON: purpose "abuse_image", pictureId, fileSha256 and issuedAt (seconds). It is signed
 * with signup_context_secret, the one secret the server and the Vault have shared since the site went
 * live; the purpose keeps it apart from a country token, whose shape is different.
 * Returns the hash, or null when anything about it is wrong or it is older than ten minutes.
 * Internal: called by admin_reject_abuse_image().
 */
create function public.signed_abuse_image_hash(target_picture_id uuid, payload text, signature text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  secret text;
  answer jsonb;
begin
  -- Step 1: the signature, before anything in the payload is read.
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'signup_context_secret';
  if coalesce(secret, '') = '' or payload is null or signature is null
     or encode(extensions.hmac(payload, secret, 'sha256'), 'hex') <> lower(signature) then
    return null;
  end if;
  -- Step 2: made for this picture, just now, with a hash in the right shape.
  answer := payload::jsonb;
  if answer ->> 'purpose' is distinct from 'abuse_image'
     or answer ->> 'pictureId' is distinct from target_picture_id::text
     or coalesce((answer ->> 'issuedAt')::bigint, 0) < extract(epoch from now())::bigint - 600
     or coalesce(answer ->> 'fileSha256', '') !~ '^[0-9a-f]{64}$' then
    return null;
  end if;
  return answer ->> 'fileSha256';
end;
$$;
revoke all on function public.signed_abuse_image_hash(uuid, text, text) from public, anon, authenticated;
comment on function public.signed_abuse_image_hash(uuid, text, text) is
  'Internal: the hash of a suspected abuse image from a payload our server signed for that picture in the last ten minutes, else null (S1-E10-18).';

/**
 * admin_reject_abuse_image: step two of the press. Writes the record, removes the picture, moves the
 * case to safeguarding and closes the account. The uploader is told later (abuse_image_notices).
 *
 * Inputs: the case; the words for the police (500 characters at most); what the uploader will read
 *   about the picture and about the account; the note for the log; the server's signed hash, needed
 *   unless the picture check already kept one.
 * Returns whether the account was closed and whether the uploader is staff.
 * Errors: check_violation for missing words ('police_description_missing') or no hash
 *   ('file_hash_missing': the record counts as failed, the picture stays hidden and the file stays).
 * What it writes: the picture's hash, the case decision, the evidence for five years, the sanction,
 *   the waiting notice and the audit log, all or nothing.
 * Called by server/abuse-image.ts, which deletes the file afterwards.
 */
create function public.admin_reject_abuse_image(
  target_case_id uuid,
  police_description text,
  picture_message text,
  account_message text,
  note_text text,
  hash_payload text default null,
  hash_signature text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases := public.abuse_image_case(target_case_id);
  picture public.picture_checks;
  earlier_status public.picture_status;
  was_closed boolean;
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
  was_closed := public.close_account_for_abuse_image(target, note_text, account_message);
  -- Step 6: a case whose police report was already logged has nothing to wait for.
  perform public.release_abuse_image_notice(target.id);
  return jsonb_build_object('accountClosed', was_closed,
    'uploaderIsStaff', exists (select 1 from public.staff_roles where staff_roles.user_id = target.user_id));
end;
$$;
revoke all on function public.admin_reject_abuse_image(uuid, text, text, text, text, text, text) from public, anon;
grant execute on function public.admin_reject_abuse_image(uuid, text, text, text, text, text, text) to authenticated;
comment on function public.admin_reject_abuse_image(uuid, text, text, text, text, text, text) is
  'Records and removes a suspected abuse image and closes the account; the uploader is told after the police report or 24 hours (S1-E10-18).';

/**
 * close_account_for_abuse_image: as in ADMIN-2e2b, but the statement of reasons waits with the notice
 * about the picture instead of being sent at once (S1-E10-18). The closed account's screen says only
 * that the account is closed.
 *
 * Returns false when there is nothing to close: a staff account (its role goes first), an account
 * already closed, or a caller without the right to close accounts.
 */
create or replace function public.close_account_for_abuse_image(found_case public.cases, note_text text, account_message text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.staff_roles where staff_roles.user_id = found_case.user_id)
     or (public.active_sanction(found_case.user_id, 'ban')).id is not null
     or not public.staff_may('user_sanctions', 'act') then
    return false;
  end if;
  perform public.admin_apply_sanction(found_case.user_id, 'ban', null, found_case.id, note_text, null);
  perform public.hold_abuse_image_notice(found_case, null, account_message);
  return true;
end;
$$;

/** admin_close_account_for_abuse_image: as before, then sends the notice if it may leave already. */
create or replace function public.admin_close_account_for_abuse_image(target_case_id uuid, note_text text, account_message text) returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.cases;
  was_closed boolean;
begin
  if not public.staff_may('safeguarding', 'act') or not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only safeguarding staff can close the account.' using errcode = 'insufficient_privilege';
  end if;
  select cases.* into target from public.cases
    join public.abuse_image_evidence on abuse_image_evidence.case_id = cases.id
    where cases.id = target_case_id;
  if target.id is null then
    raise exception 'This case has no suspected abuse image.' using errcode = 'no_data_found';
  end if;
  if btrim(coalesce(note_text, '')) = '' or btrim(coalesce(account_message, '')) = ''
     or char_length(account_message) > 4000 then
    raise exception 'Write the note and the message.' using errcode = 'check_violation';
  end if;
  was_closed := public.close_account_for_abuse_image(target, note_text, account_message);
  -- The notice leaves now when the police report is already logged (S1-E10-18).
  perform public.release_abuse_image_notice(target.id);
  return was_closed;
end;
$$;

/**
 * admin_hold_abuse_image_notice: records that the police asked us not to tell the uploader yet, or,
 * with an empty date, that they no longer do.
 *
 * Inputs: the case; the police force or officer, their reference and the last day to wait, at most
 *   six months ahead (a longer wait needs a new request).
 * Errors: insufficient_privilege without the safeguarding permission; no_data_found when no notice
 *   waits; check_violation for a missing name, reference or a date outside the six months.
 * Called by the case page (AbuseImageEvidencePanel).
 */
create function public.admin_hold_abuse_image_notice(
  target_case_id uuid, police_name text, police_reference text, wait_until date)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  waiting public.abuse_image_notices;
  today date := (now() at time zone 'Europe/Bucharest')::date;
begin
  -- Step 1: the permission, and a notice that still waits.
  if not public.staff_may('safeguarding', 'act') then
    raise exception 'Only safeguarding staff can hold a notice.' using errcode = 'insufficient_privilege';
  end if;
  select * into waiting from public.abuse_image_notices
    where abuse_image_notices.case_id = target_case_id and abuse_image_notices.sent_at is null for update;
  if waiting.id is null then
    raise exception 'No notice waits on this case.' using errcode = 'no_data_found';
  end if;
  -- Step 2: a hold is only ever a recorded request with an end.
  if wait_until is not null and (btrim(coalesce(police_name, '')) = '' or btrim(coalesce(police_reference, '')) = ''
      or wait_until < today or wait_until > today + interval '6 months') then
    raise exception 'Name the police, their reference and a day within six months.' using errcode = 'check_violation';
  end if;
  update public.abuse_image_notices set
    police_hold_until = wait_until,
    police_hold_name = case when wait_until is not null then btrim(police_name) end,
    police_hold_reference = case when wait_until is not null then btrim(police_reference) end
  where abuse_image_notices.id = waiting.id;
  perform public.log_staff_action(
    case when wait_until is null then 'safeguarding.notice_hold_ended' else 'safeguarding.notice_held' end,
    'abuse_image_notices', waiting.id::text, waiting.user_id, null,
    jsonb_build_object('until', waiting.police_hold_until, 'reference', waiting.police_hold_reference),
    jsonb_build_object('until', wait_until, 'name', btrim(police_name), 'reference', btrim(police_reference)));
  -- Step 3: with the hold gone the notice may be free to leave.
  perform public.release_abuse_image_notice(target_case_id);
  return true;
end;
$$;
revoke all on function public.admin_hold_abuse_image_notice(uuid, text, text, date) from public, anon;
grant execute on function public.admin_hold_abuse_image_notice(uuid, text, text, date) to authenticated;
comment on function public.admin_hold_abuse_image_notice(uuid, text, text, date) is
  'Records a police request to wait before telling the uploader, with its reference and end date, or ends it (S1-E10-18).';

/**
 * admin_log_referral: as in S1-E10-10, plus the "This is the police report" tick, which lets a
 * waiting abuse image notice leave. The version without the tick is dropped, so only one exists;
 * a page opened before this release sends no tick and logs a referral that isn't the police report.
 */
drop function public.admin_log_referral(uuid, text, text, text);
create function public.admin_log_referral(target_case_id uuid, authority_name text, authority_reference text default null, note_text text default null, is_police_report boolean default false) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.cases;
  new_referral_id uuid;
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) or not public.staff_may('safeguarding', 'act') then
    raise exception 'Only safeguarding staff can log a referral.' using errcode = 'insufficient_privilege';
  end if;
  if btrim(coalesce(authority_name, '')) = '' then
    raise exception 'Name the authority.' using errcode = 'check_violation';
  end if;
  insert into public.safeguarding_referrals (case_id, user_id, authority_name, authority_reference, note, is_police_report)
  values (target.id, (select auth.uid()), btrim(authority_name), nullif(btrim(coalesce(authority_reference, '')), ''),
          nullif(btrim(coalesce(note_text, '')), ''), coalesce(admin_log_referral.is_police_report, false))
  returning id into new_referral_id;
  perform public.log_staff_action('safeguarding.referred', 'safeguarding_referrals', new_referral_id::text, target.user_id,
    nullif(btrim(coalesce(note_text, '')), ''), null,
    jsonb_build_object('case_id', target.id, 'authority_name', btrim(authority_name), 'authority_reference', authority_reference,
      'is_police_report', coalesce(admin_log_referral.is_police_report, false)));
  -- Once the police report is logged, a waiting notice about an abuse image may leave. Any other
  -- referral changes nothing here: release_abuse_image_notice() reads the tick (S1-E10-18).
  perform public.release_abuse_image_notice(target.id);
  return new_referral_id;
end;
$$;
revoke all on function public.admin_log_referral(uuid, text, text, text, boolean) from public, anon;
grant execute on function public.admin_log_referral(uuid, text, text, text, boolean) to authenticated;
comment on function public.admin_log_referral(uuid, text, text, text, boolean) is
  'Safeguarding staff log a referral of a case to an authority, and tick the police report; logged (S1-E10-10, S1-E10-18; DSA art. 18).';

/** admin_case_referrals: as in S1-E10-10, saying which referral is the police report (S1-E10-18). */
create or replace function public.admin_case_referrals(target_case_id uuid) returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.cases where id = target_case_id and public.may_see_case(is_safeguarding))
     or not public.staff_may('safeguarding', 'view') then
    raise exception 'Only safeguarding staff see referrals.' using errcode = 'insufficient_privilege';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('authority_name', referrals.authority_name,
        'authority_reference', referrals.authority_reference, 'note', referrals.note,
        'referred_at', referrals.referred_at, 'referred_by', profiles.handle,
        'is_police_report', referrals.is_police_report) order by referrals.referred_at)
    from public.safeguarding_referrals as referrals
    join public.profiles on profiles.id = referrals.user_id
    where referrals.case_id = target_case_id), '[]'::jsonb);
end;
$$;

/** notify_case_decided: as in S1-E10-09, but an uploader whose notice waits is told when it leaves. */
create or replace function public.notify_case_decided() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  reporter_id uuid;
  statement_id uuid;
begin
  if new.status = 'decided' and old.status is distinct from 'decided' then
    -- Step 1: the owner, with the newest statement stored with the case. A removal order that
    -- forbids telling the uploader (TCO art. 11(3); S1-E10-09) leaves them with no statement and
    -- no notification. A picture removed as a sexual image of a minor tells them later: the notice
    -- waits for the police report (abuse_image_notices, S1-E10-18).
    select statements_of_reasons.id into statement_id from public.statements_of_reasons
    where statements_of_reasons.case_id = new.id order by statements_of_reasons.issued_at desc limit 1;
    if not (new.source = 'authority_order' and new.decision <> 'no_action' and statement_id is null)
       and not exists (select 1 from public.abuse_image_notices
                       where abuse_image_notices.case_id = new.id and abuse_image_notices.picture_message is not null) then
      perform public.notify(new.user_id, 'moderation_decision', null,
        jsonb_build_object('case_id', new.id, 'decision', new.decision, 'statement_id', statement_id));
    end if;
    -- Step 2: each reporter once.
    for reporter_id in
      select distinct reports.user_id from public.reports
      where reports.case_id = new.id and reports.user_id <> new.user_id
    loop
      perform public.notify(reporter_id, 'report_outcome', null,
        jsonb_build_object('case_id', new.id, 'decision', new.decision));
    end loop;
  end if;
  return null;
end;
$$;

/** admin_decide_case: as in QA-9, but a case with a suspected abuse image is decided only by its own step. */
create or replace function public.admin_decide_case(target_case_id uuid, chosen_action public.moderation_action, note_text text, suspension_days integer default null, message_to_person text default null) returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  -- Step 1: may act, and may see this case.
  select * into target from public.cases where id = target_case_id for update;
  if target.id is null or not public.may_see_case(target.is_safeguarding) or not public.staff_may('moderation', 'act') then
    raise exception 'You can''t decide this case.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a note is required; a decided case stays decided; a public note goes on a story or a
  -- chapter only.
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write a note with the decision.' using errcode = 'check_violation';
  end if;
  if char_length(coalesce(message_to_person, '')) > 4000 then
    raise exception 'The message to the person is too long.' using errcode = 'check_violation';
  end if;
  if target.status <> 'open' then
    raise exception 'This case is already decided.' using errcode = 'check_violation';
  end if;
  if chosen_action = 'public_note' and target.item_type not in ('story', 'chapter') then
    raise exception 'A public note goes on a story or a chapter only.' using errcode = 'check_violation';
  end if;
  -- Step 2b: a suspected abuse image goes through its own step, which holds the notice back until
  -- the police report (S1-E10-18); deciding it here would tell the uploader at once.
  if chosen_action <> 'no_action' and exists (
      select 1 from public.abuse_image_evidence where abuse_image_evidence.case_id = target.id) then
    raise exception 'Use "Sexual image of a minor" on this case.' using errcode = 'check_violation',
      hint = 'use_abuse_image_step';
  end if;
  -- Step 3: "restrict" (QA-9) is for a story readers can still see, and not already restricted.
  if chosen_action = 'restrict' then
    perform public.require_story_restrictable_by_case(target);
  end if;
  -- Step 4: the shared steps, with the statement of reasons.
  perform public.decide_case(target, chosen_action, note_text, message_to_person, suspension_days, true);
  return true;
end;
$$;

/**
 * admin_abuse_image_evidence: as in ADMIN-2e2b, plus the police report and the waiting notice; every
 * opening is written to the audit log, so the function is no longer "stable".
 */
create or replace function public.admin_abuse_image_evidence(target_case_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  found public.abuse_image_evidence;
begin
  if not public.staff_may('safeguarding', 'view') then
    raise exception 'Only safeguarding staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  select * into found from public.abuse_image_evidence where abuse_image_evidence.case_id = target_case_id;
  if found.id is null then
    return null;
  end if;
  -- Every opening of the record is logged (Nora, 23 Dec 2026; S1-E10-18).
  perform public.log_staff_action('safeguarding.abuse_image_evidence_viewed', 'abuse_image_evidence',
    found.id::text, found.user_id);
  return (select jsonb_build_object(
      'id', evidence.id, 'source', evidence.source, 'uploadedAt', evidence.uploaded_at,
      'reportedAt', evidence.reported_at, 'fileSha256', evidence.file_sha256,
      'hasScrambledIp', evidence.uploader_ip_scrambled is not null, 'ipPeriod', evidence.uploader_ip_period,
      'description', evidence.description,
      'describedBy', (select profiles.handle from public.profiles where profiles.id = evidence.described_by_user_id),
      'keepUntil', evidence.keep_until, 'legalHold', evidence.legal_hold,
      'legalHoldReason', evidence.legal_hold_reason,
      'accountClosed', (public.active_sanction(evidence.user_id, 'ban')).id is not null,
      'uploaderIsStaff', exists (select 1 from public.staff_roles where staff_roles.user_id = evidence.user_id),
      'policeReported', public.is_reported_to_police(evidence.case_id),
      'notice', (select jsonb_build_object('isWaiting', notices.sent_at is null, 'dueAt', notices.due_at,
                   'sentAt', notices.sent_at, 'policeHoldUntil', notices.police_hold_until,
                   'policeHoldName', notices.police_hold_name, 'policeHoldReference', notices.police_hold_reference)
                 from public.abuse_image_notices as notices where notices.case_id = evidence.case_id),
      'uploaderLocale', (select profiles.locale from public.profiles where profiles.id = evidence.user_id))
    from public.abuse_image_evidence as evidence where evidence.id = found.id);
end;
$$;

-- "Sexual image of a minor" has its own two steps now, so the words for the police leave this one.
drop function public.admin_reject_picture(uuid, text, text, text, text, text);

/**
 * admin_reject_picture: rejects a picture waiting for a reviewer, for any reason but a sexual image of a
 * minor, which goes through admin_hide_abuse_image() and admin_reject_abuse_image() (S1-E10-18).
 *
 * Inputs: the case; a reason from the setting picture_reject_reasons; the message the uploader gets as
 *   a statement of reasons (DSA art. 17); the note for the log.
 * Errors: insufficient_privilege without the picture review permission; check_violation for an unknown
 *   reason, blank words, a decided case, or the minor reason (hint 'use_abuse_image_step').
 * Called by Pictures to check (api/picturesToCheck.ts).
 */
create function public.admin_reject_picture(
  target_case_id uuid, reason_key text, message_to_person text, note_text text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases := public.picture_review_case(target_case_id);
  earlier_status public.picture_status;
begin
  -- Step 1: a known reason, a message for the person and a note for staff.
  if reason_key = 'sexual_image_of_minor' then
    raise exception 'Use the step for a sexual image of a minor.' using errcode = 'check_violation',
      hint = 'use_abuse_image_step';
  end if;
  if not exists (select 1 from public.settings, jsonb_array_elements_text(settings.value) as allowed(reason)
                 where settings.key = 'picture_reject_reasons' and allowed.reason = reason_key) then
    raise exception 'Choose what the picture shows.' using errcode = 'check_violation';
  end if;
  if btrim(coalesce(message_to_person, '')) = '' or btrim(coalesce(note_text, '')) = ''
     or char_length(message_to_person) > 4000 then
    raise exception 'Write the message and the note.' using errcode = 'check_violation';
  end if;
  -- Step 2: the statement first, so the case's notification links it when the case is decided.
  perform public.issue_statement_of_reasons(target.user_id, 'remove', 'terms', 'picture_check', message_to_person,
    jsonb_build_object('case_id', target.id, 'item_type', 'picture', 'item_id', target.item_id,
      'automated_detection', target.source = 'picture_check'));
  -- Step 3: remove it through the case (moderate_item, the decision trigger, notifications, audit).
  -- The log keeps the status the picture really had: a reported one was on show, not held.
  select picture_checks.status into earlier_status from public.picture_checks where picture_checks.id = target.item_id;
  perform public.decide_case(target, 'remove', note_text, message_to_person, null, false);
  perform public.log_staff_action('picture.rejected', 'picture_checks', target.item_id::text, target.user_id,
    note_text, jsonb_build_object('status', earlier_status),
    jsonb_build_object('status', 'removed', 'reason', reason_key));
  return true;
end;
$$;
revoke all on function public.admin_reject_picture(uuid, text, text, text) from public, anon;
grant execute on function public.admin_reject_picture(uuid, text, text, text) to authenticated;
comment on function public.admin_reject_picture(uuid, text, text, text) is
  'Rejects a waiting picture with a statement of reasons; a sexual image of a minor has its own step (ADMIN-2 part e1b, S1-E10-18).';

-- Quote card pictures can be reported too, so their file may go the same way as the others.
drop policy abuse_image_files_select_to_delete on storage.objects;
drop policy abuse_image_files_delete on storage.objects;

/**
 * abuse_image_files_select_to_delete: lets the uploader or the rejecting picture reviewer reach a
 * suspected abuse image's file only so it can be deleted (Storage reads a file before removing it).
 */
create policy abuse_image_files_select_to_delete
  on storage.objects for select to authenticated
  using (bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images', 'space-banners', 'signature-pictures',
                       'quote-card-pictures')
         and public.abuse_image_file_may_go(bucket_id, name));

/**
 * abuse_image_files_delete: the uploader or the rejecting picture reviewer deletes a suspected abuse
 * image's file at once (Robert's brief of 2 Nov 2026, section 4: the image is never kept).
 */
create policy abuse_image_files_delete
  on storage.objects for delete to authenticated
  using (bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images', 'space-banners', 'signature-pictures',
                       'quote-card-pictures')
         and public.abuse_image_file_may_go(bucket_id, name));

/* ---------- 3. Reporting: nothing new is lost ---------- */

/** report_item: as in S1-E2-07c, with the pause and the "same report twice" rule changed (S1-E10-20). */
create or replace function public.report_item(item_type public.reportable_type, item_reference text, reason public.report_reason, details text default null, copy_details jsonb default null) returns table (report_reference text, received_at timestamp with time zone)
language plpgsql security definer
set search_path = ''
as $$
declare
  reporter_id uuid := (select auth.uid());
  pause public.sanctions;
  item record;
  existing public.reports;
  new_report public.reports;
  hourly_limit integer := coalesce(public.setting_value('report_hourly_limit'), '20')::text::integer;
  sent_in_hour integer;
  oldest_in_hour timestamptz;
  -- The source fields count only for a copied-work report.
  copy jsonb := case when reason = 'copied_published_work' then coalesce(copy_details, '{}'::jsonb) else '{}'::jsonb end;
begin
  -- Step 1: signed in, whatever the account's state.
  if reporter_id is null then
    raise exception 'Log in to report something.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1a: staff report and act only on the staff site; on the main site they read
  -- (Robert, 1 Dec 2026; S1-E2-07c).
  if public.is_staff_account(reporter_id) then
    raise exception 'Staff accounts act on the staff site, not here.'
      using errcode = 'insufficient_privilege', hint = 'staff_account';
  end if;
  -- Step 1b: a paused reporter waits (S1-E10-06, Q83), except where someone may be in danger: those
  -- four reasons always get through (S1-E10-20; DSA arts 16 and 18). The hourly limit still counts.
  pause := public.active_sanction(reporter_id, 'reporting_pause');
  if pause.id is not null
     and reason not in ('child_sexual_content', 'threat_to_minor', 'self_harm', 'terrorism') then
    raise exception 'Your reporting is paused until %.', pause.ends_at using errcode = 'object_not_in_prerequisite_state';
  end if;
  -- Step 2: the item, and whose it is; never one's own.
  select * into item from public.reportable_item_owner(item_type, item_reference);
  if item.owner_user_id = reporter_id then
    raise exception 'You can''t report your own %.', item_type using errcode = 'check_violation';
  end if;
  -- Step 3: the same report twice within a day gives the same reference. Another reason or new words
  -- are new information, so they are saved and reach the case (S1-E10-20).
  select * into existing from public.reports
    where reports.user_id = reporter_id and reports.item_type = report_item.item_type
      and reports.item_id = item.item_id and reports.created_at > now() - interval '24 hours'
      and reports.reason = report_item.reason
      and coalesce(reports.details, '') = coalesce(btrim(report_item.details), '')
      and coalesce(reports.copy_source_title, '') = coalesce(btrim(copy ->> 'sourceTitle'), '')
      and coalesce(reports.copy_source_author, '') = coalesce(btrim(copy ->> 'sourceAuthor'), '')
      and coalesce(reports.copy_source_reference, '') = coalesce(btrim(copy ->> 'sourceReference'), '')
      and coalesce(reports.copy_source_passage, '') = coalesce(btrim(copy ->> 'sourcePassage'), '')
      and coalesce(reports.reported_passage, '') = coalesce(btrim(copy ->> 'reportedPassage'), '')
    order by reports.created_at desc limit 1;
  if existing.id is not null then
    return query select existing.reference, existing.created_at;
    return;
  end if;
  -- Step 4: the hourly limit, with how long to wait (S1-E10-12).
  select count(*)::integer, min(reports.created_at) into sent_in_hour, oldest_in_hour
  from public.reports
  where reports.user_id = reporter_id and reports.created_at > now() - interval '1 hour';
  if sent_in_hour >= hourly_limit then
    raise exception 'Too many reports in an hour. Wait % minutes.', public.wait_minutes_until_free(oldest_in_hour)
      using errcode = 'program_limit_exceeded', hint = 'wait_minutes:' || public.wait_minutes_until_free(oldest_in_hour);
  end if;
  -- Step 5: the row, with the reporter's age group, a reference and the source (S1-E10-08).
  insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, details,
                              reporter_age_band, reference, copy_source_title, copy_source_author,
                              copy_source_reference, copy_source_passage, reported_passage)
  values (reporter_id, item_type, item.item_id, item.owner_user_id, reason, nullif(btrim(details), ''),
          public.age_band(), 'R-' || lpad(nextval('public.report_reference_seq')::text, 6, '0'),
          nullif(btrim(copy ->> 'sourceTitle'), ''), nullif(btrim(copy ->> 'sourceAuthor'), ''),
          nullif(btrim(copy ->> 'sourceReference'), ''), nullif(btrim(copy ->> 'sourcePassage'), ''),
          nullif(btrim(copy ->> 'reportedPassage'), ''))
  returning * into new_report;
  -- Step 6: the case: opened, or joined when the item already has one (S1-E10-03a).
  update public.reports set case_id = public.attach_report_to_case(new_report)
    where reports.id = new_report.id;
  return query select new_report.reference, new_report.created_at;
end;
$$;

/** attach_report_to_case: as in PICTURES-LIVE, with the graver reason shown first (S1-E10-20). */
create or replace function public.attach_report_to_case(new_report public.reports) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  reason_tier public.report_reason_tiers;
  open_case public.cases;
  new_deadline timestamptz;
  own_rank integer;
  is_graver boolean;
begin
  select * into reason_tier from public.report_reason_tiers where reason = new_report.reason;
  own_rank := public.tier_rank(reason_tier.tier);
  -- Step 0 (PICTURES-LIVE): no check runs before a picture shows, so a report about a picture is
  -- looked at the same day at the latest, whatever reason the reporter picked.
  if new_report.item_type = 'picture' and public.tier_rank(reason_tier.tier) > public.tier_rank('same_day') then
    reason_tier.tier := 'same_day';
  end if;
  select * into open_case from public.cases
    where item_type = new_report.item_type and item_id = new_report.item_id and status = 'open'
    for update;
  if open_case.id is null then
    -- Step 1: a new case, referenced like its first report.
    insert into public.cases (reference, user_id, item_type, item_id, source, tier, received_at,
                              deadline_at, top_reason, report_count, reporter_under_18, is_safeguarding)
    values (new_report.reference, new_report.reported_user_id, new_report.item_type, new_report.item_id,
            'report', reason_tier.tier, new_report.created_at,
            new_report.created_at + make_interval(hours => public.tier_hours(reason_tier.tier)),
            new_report.reason, 1, new_report.reporter_age_band in ('under_13', '13_to_15', '16_to_17'),
            reason_tier.is_safeguarding)
    returning * into open_case;
    return open_case.id;
  end if;
  -- Step 2: join the open case; the more urgent tier and the earliest deadline win. The reason shown
  -- first is the graver one by its own tier: every picture case is same-day already, so comparing with
  -- the case's tier would leave "spam" on top of a report about a child (S1-E10-20).
  is_graver := open_case.top_reason is null
    or (reason_tier.is_safeguarding and not open_case.is_safeguarding)
    or own_rank < (select public.tier_rank(tiers.tier) from public.report_reason_tiers as tiers
                   where tiers.reason = open_case.top_reason);
  new_deadline := open_case.received_at + make_interval(hours => public.tier_hours(reason_tier.tier));
  update public.cases set
    report_count = report_count + 1,
    reporter_under_18 = reporter_under_18 or new_report.reporter_age_band in ('under_13', '13_to_15', '16_to_17'),
    is_safeguarding = is_safeguarding or reason_tier.is_safeguarding,
    tier = case when public.tier_rank(reason_tier.tier) < public.tier_rank(tier) then reason_tier.tier else tier end,
    top_reason = case when is_graver then new_report.reason else top_reason end,
    deadline_at = least(deadline_at, new_deadline)
  where id = open_case.id;
  return open_case.id;
end;
$$;

/**
 * reportable_pictures: the uploaded pictures on a story, profile, space or forum post that the caller
 * sees, so the report dialog can ask "The picture?" and report it as a picture (S1-E10-20).
 *
 * Inputs: the item's type and reference, as report_item() takes them.
 * Returns the picture's ID and kind; nothing for a drawn cover, initials, the caller's own pictures or
 *   an item the caller can't see. Never the uploader or the file's address.
 * Errors: none; an unknown item has no pictures.
 * Called by the report dialog (src/features/reporting/api/reports.ts).
 */
create function public.reportable_pictures(item_type public.reportable_type, item_reference text)
returns table (picture_id uuid, picture_kind public.picture_kind)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  item record;
begin
  -- Step 1: the item, by the same rules as reporting it.
  if (select auth.uid()) is null or item_type not in ('story', 'profile', 'space', 'forum_post') then
    return;
  end if;
  begin
    select * into item from public.reportable_item_owner(item_type, item_reference);
  exception when check_violation then
    return;
  end;
  -- Step 2: its uploaded pictures that show right now, the caller's own left out.
  return query
    select pictures.id, pictures.kind from public.picture_checks as pictures
    where pictures.user_id <> (select auth.uid())
      and public.picture_is_visible(pictures.bucket, pictures.path)
      and case item_type
        when 'story' then exists (select 1 from public.stories where stories.id = item.item_id
          and pictures.bucket = 'covers' and pictures.path in (stories.cover_tall_path, stories.cover_square_path))
        when 'profile' then exists (select 1 from public.profiles where profiles.id = item.item_id
          and profiles.avatar_picture_id = pictures.id)
        when 'space' then exists (select 1 from public.spaces where spaces.id = item.item_id
          and pictures.id in (spaces.banner_picture_id, spaces.logo_picture_id))
        -- A forum post shows its writer's signature picture (S1-E8-08).
        else exists (select 1 from public.profiles where profiles.id = item.owner_user_id
          and profiles.signature_picture_id = pictures.id)
      end
    order by pictures.kind;
end;
$$;
revoke all on function public.reportable_pictures(public.reportable_type, text) from public, anon;
grant execute on function public.reportable_pictures(public.reportable_type, text) to authenticated;
comment on function public.reportable_pictures(public.reportable_type, text) is
  'The uploaded pictures on a story, profile, space or forum post that the caller sees, for the report dialog (S1-E10-20).';

/* ---------- 4. Staff see what waits ---------- */

/**
 * today_notice_items: public notices nobody matched to an item yet, as rows of Staff > Today.
 *
 * A removal order has one hour (Regulation (EU) 2021/784 art. 3(3)); any other notice is looked at
 * the same day, because nothing else brings it to a person (S1-E10-20; DSA art. 16).
 * Internal: called by today_moderation_items() and staff_dashboard(), which check the caller.
 */
create function public.today_notice_items()
returns table (kind text, record_id text, label text, detail text, deadline_at timestamptz,
               waiting_since timestamptz, action text, is_removal_order boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select 'notice', notices.id::text, notices.reference, left(notices.content_url, 200),
    notices.received_at + case when notices.kind = 'removal_order' then interval '1 hour'
      else make_interval(hours => public.tier_hours('same_day')) end,
    notices.received_at, 'open', notices.kind = 'removal_order'
  from public.public_notices as notices
  where notices.case_id is null and notices.closed_at is null;
$$;
revoke all on function public.today_notice_items() from public, anon, authenticated;
comment on function public.today_notice_items() is
  'Internal: public notices nobody matched yet, with a same-day deadline, for Today and the numbers (S1-E10-20).';

/** today_moderation_items: as in S1-E11-41, plus unmatched notices and missing police reports. */
create or replace function public.today_moderation_items() returns table (kind text, record_id text, label text, detail text, deadline_at timestamp with time zone, waiting_since timestamp with time zone, action text, is_removal_order boolean)
language sql stable security definer
set search_path = ''
as $$
  -- Step 1: open cases and held pictures, the same rows the queue and staff_dashboard() count.
  select
    -- A reported picture opens as a case: Pictures to check lists only what the check held (S1-E10-18).
    case when cases.item_type = 'picture' and not cases.is_safeguarding
           and cases.source in ('picture_review', 'picture_check') then 'picture' else 'case' end,
    cases.id::text,
    cases.reference,
    public.reportable_item_summary(cases.item_type, cases.item_id),
    cases.deadline_at,
    cases.received_at,
    case
      when cases.claimed_by_user_id is null
        or cases.claimed_at < now() - make_interval(mins =>
          coalesce((public.setting_value('case_claim_minutes'))::text::integer, 60))
        then 'claim'
      else 'open'
    end,
    cases.source = 'authority_order'
  from public.cases
  where cases.status = 'open'
    and public.may_see_case(cases.is_safeguarding)
  union all
  -- Step 2: moderator mail still open (S1-E10-11), unassigned or assigned to the caller.
  select 'mail', threads.reference, threads.reference, threads.subject, null::timestamptz,
    threads.last_message_at, 'open', false
  from public.moderator_mail_threads as threads
  where threads.status = 'open'
    and (threads.assigned_to_user_id is null or threads.assigned_to_user_id = auth.uid())
  union all
  -- Step 3: public notices nobody matched to an item yet (S1-E10-20).
  select * from public.today_notice_items()
  union all
  -- Step 4: abuse images whose police report isn't logged yet, for safeguarding staff (S1-E10-18).
  -- The deadline is 24 hours: past it the notice to the uploader has left anyway, so the row turns
  -- to the warning colour until someone logs the report.
  select 'police_report', evidence.case_id::text, evidence.case_reference, null,
    evidence.reported_at + interval '24 hours', evidence.reported_at, 'open', false
  from public.abuse_image_evidence as evidence
  where evidence.case_id is not null and public.staff_may('safeguarding', 'act')
    and not public.is_reported_to_police(evidence.case_id);
$$;

/** staff_dashboard: as in S1-E11-41, counting reported pictures and unmatched notices too (S1-E10-20). */
create or replace function public.staff_dashboard() returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  numbers jsonb := '{}'::jsonb;
  may_see_safeguarding boolean := public.staff_may('safeguarding', 'view');
begin
  -- Step 1: only a live staff session gets numbers (architecture 1.8.1).
  if not public.is_staff_session() then
    raise exception 'Only staff in a staff session can see the dashboard.'
      using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: moderation: reports waiting for a decision (a picture someone reported included), the
  -- public notices nobody matched to an item yet, those past their deadline, the
  -- pictures waiting for a reviewer and the removal orders still open (the same cases admin_pictures_to_check() lists, counted
  -- here without opening any file).
  if public.staff_may('moderation', 'view') then
    numbers := numbers || jsonb_build_object('moderation', jsonb_build_object(
      'waiting', (select count(*) from public.cases
        where cases.status = 'open' and (cases.item_type <> 'picture' or cases.is_safeguarding
               or cases.source not in ('picture_review', 'picture_check'))
          and (not cases.is_safeguarding or may_see_safeguarding))
        + (select count(*) from public.today_notice_items()),
      'overdue', (select count(*) from public.cases
        where cases.status = 'open' and (cases.item_type <> 'picture' or cases.is_safeguarding
               or cases.source not in ('picture_review', 'picture_check')) and cases.deadline_at < now()
          and (not cases.is_safeguarding or may_see_safeguarding))
        + (select count(*) from public.today_notice_items() as notices where notices.deadline_at < now()),
      -- Only how many, never which: someone who can't open these cases can still fetch a person who
      -- can (S1-E10-20). Zero for safeguarding staff, who see the cases themselves.
      'safeguardingWaiting', (select count(*) from public.cases
        where cases.status = 'open' and cases.is_safeguarding and not may_see_safeguarding),
      'pictures', (select count(*) from public.cases
        join public.picture_checks as picture on picture.id = cases.item_id
        where cases.item_type = 'picture' and cases.status = 'open' and not cases.is_safeguarding
          and cases.source in ('picture_review', 'picture_check') and picture.status = 'held'),
      -- Removal orders still open (S1-E10-09). They are already counted in "waiting"; the side
      -- menu needs them apart, to open the Safety group and show its number in the warning colour
      -- on every staff page (S1-E11-41). Every moderator sees these cases in the queue anyway, so
      -- the count tells them nothing new.
      'removalOrders', (select count(*) from public.cases
        where cases.status = 'open' and cases.source = 'authority_order'
          and (not cases.is_safeguarding or may_see_safeguarding))));
  end if;

  -- Step 3: appeals waiting for a second moderator (S1-E10-07).
  if public.staff_may('appeals', 'view') then
    numbers := numbers || jsonb_build_object('appeals', jsonb_build_object(
      'open', (select count(*) from public.appeals where appeals.status = 'open')));
  end if;

  -- Step 4: teacher checks waiting for staff (S1-E2-11).
  if public.staff_may('schools', 'view') then
    numbers := numbers || jsonb_build_object('schools', jsonb_build_object(
      'teacherChecks', (select count(*) from public.teacher_checks
        where teacher_checks.status = 'waiting_for_staff')));
  end if;

  -- Step 5: data requests still open, and those past their legal deadline (GDPR art. 12(3):
  -- one month, extendable by two; S1-E11-09).
  if public.staff_may('data_requests', 'view') then
    numbers := numbers || jsonb_build_object('dataRequests', jsonb_build_object(
      'open', (select count(*) from public.data_requests where data_requests.state = 'open'),
      'overdue', (select count(*) from public.data_requests
        where data_requests.state = 'open'
          and coalesce(data_requests.extended_to, data_requests.due_on) < current_date)));
  end if;

  -- Step 6: support tickets that still need the team (new or open; S1-E11-13).
  if public.staff_may('support_tickets', 'view') then
    numbers := numbers || jsonb_build_object('supportTickets', jsonb_build_object(
      'open', (select count(*) from public.support_tickets
        where support_tickets.status in ('new', 'open'))));
  end if;

  -- Step 7: sign-ups in the last 7 days, an aggregate the metrics area already shows (S1-E11-04).
  if public.staff_may('metrics', 'view') then
    numbers := numbers || jsonb_build_object('metrics', jsonb_build_object(
      'signUpsThisWeek', (select count(*) from public.profiles
        where profiles.created_at > now() - interval '7 days' and profiles.deleted_at is null)));
  end if;

  -- Step 8: calls that failed on our side or the network, and browser crashes, in the last
  -- 24 hours (LOGS-1). A refused call (client_error) is often the rules working, so it isn't
  -- counted as a failure here.
  if public.staff_may('call_log', 'view') then
    numbers := numbers || jsonb_build_object('logs', jsonb_build_object(
      'failedCalls', (select count(*) from public.call_log
        where call_log.created_at > now() - interval '24 hours'
          and call_log.outcome in ('server_error', 'network_error')),
      'crashes', (select count(*) from public.client_errors
        where client_errors.created_at > now() - interval '24 hours')));
  end if;

  -- Step 9: people still waiting on the list (WAITLIST-1).
  if public.staff_may('waitlist', 'view') then
    numbers := numbers || jsonb_build_object('waitlist', jsonb_build_object(
      'waiting', (select count(*) from public.waitlist_entries
        join public.profiles on profiles.id = waitlist_entries.user_id
        where waitlist_entries.admitted_at is null and profiles.deleted_at is null)));
  end if;

  return numbers;
end;
$$;

/**
 * staff_permission_gaps: which of the two permissions a report about a child needs, safeguarding and
 * picture_review, nobody on the team can use right now. Without them such a case waits unseen.
 *
 * Returns the missing permissions; an empty list when both are covered. A person counts when their
 * account is live and holds a role that opens the area; an intern never reviews pictures.
 * Errors: insufficient_privilege for anyone who can't see Roles.
 * Called by the Roles page (api/staffRoles.ts).
 */
create function public.staff_permission_gaps()
returns public.staff_permission[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  has_safeguarding boolean;
  has_picture_review boolean;
begin
  if not public.staff_may('roles', 'view') then
    raise exception 'Only an owner or admin can see the staff list.' using errcode = 'insufficient_privilege';
  end if;
  has_safeguarding := exists (
    select 1 from public.staff_permissions
    join public.staff_roles on staff_roles.user_id = staff_permissions.user_id
    join public.staff_role_areas on staff_role_areas.role = staff_roles.role
      and staff_role_areas.area = 'safeguarding' and staff_role_areas.access = 'act'
    join public.profiles on profiles.id = staff_permissions.user_id and profiles.deleted_at is null
    where staff_permissions.permission = 'safeguarding');
  has_picture_review := exists (
    select 1 from public.staff_permissions
    join public.staff_roles on staff_roles.user_id = staff_permissions.user_id
    join public.profiles on profiles.id = staff_permissions.user_id and profiles.deleted_at is null
    where staff_permissions.permission = 'picture_review'
      and public.is_picture_reviewer(staff_permissions.user_id));
  return array_remove(array[
    case when not has_safeguarding then 'safeguarding'::public.staff_permission end,
    case when not has_picture_review then 'picture_review'::public.staff_permission end], null);
end;
$$;
revoke all on function public.staff_permission_gaps() from public, anon;
grant execute on function public.staff_permission_gaps() to authenticated;
comment on function public.staff_permission_gaps() is
  'Which of safeguarding and picture review nobody on the team holds, for the warning on Roles (S1-E10-20).';

/**
 * admin_case_picture(target_case_id uuid) returns jsonb: the picture a case is about, for the case
 * page (S1-E10-05). The same as before, plus the uploader's language, because "Sexual image of a
 * minor" can now be pressed on the case page and its notice is written in that language (S1-E10-18).
 * Returns null when the case isn't about a picture. Errors: 42501 for anyone who can't see the case.
 */
create or replace function public.admin_case_picture(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
  can_see boolean := public.is_picture_reviewer((select auth.uid()));
  picture public.picture_checks;
begin
  -- Step 1: the case must be one the caller may see.
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.staff_may('moderation', 'view') or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  if target.item_type <> 'picture' then
    return null;
  end if;
  -- Step 2: the picture; its file only for reviewers, and that opening is logged.
  select * into picture from public.picture_checks where picture_checks.id = target.item_id;
  if can_see and picture.id is not null then
    perform public.record_picture_opened(picture.id, 'moderation_case');
  end if;
  return (select jsonb_build_object('id', picture.id, 'kind', picture.kind,
      'bucket', case when can_see then picture.bucket end, 'path', case when can_see then picture.path end,
      'canSee', can_see, 'status', picture.status,
      'flags', picture.flags, 'provider', picture.provider, 'attempts', picture.attempts,
      'checked_at', picture.checked_at,
      'uploaderLocale', (select profiles.locale from public.profiles where profiles.id = picture.user_id),
      'story', (select jsonb_build_object('slug', stories.slug, 'title', stories.title)
                from public.stories where stories.id = picture.story_id))
    where picture.id is not null);
end;
$$;

/* ---------- The export list (QA-7) ---------- */

-- The same list as before with the waiting notices added: every staff table with a user_id is in
-- Download my data or says why it is left out (GDPR art. 15; database test 298).
create or replace function public.data_export_held_tables() returns table (table_name text, is_included boolean, why_left_out text)
    language sql immutable
    set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_notices', false, 'a notice that waits until the police report about a suspected child abuse image is logged; naming it before then could harm an investigation (GDPR art. 23; lawyer to check), and once it leaves the person has it as a statement of reasons, which is included'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('page_search_overrides', false, 'user_id is the admin who wrote a page''s search title and description, not data about their account'),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('prompt_picks', false, 'user_id is the staff member who chose a story for Prompt picks, not data about their account; the pick itself shows on the Writers'' hub, and the writer''s story is in their own export'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_preferences', false, 'a staff member''s own side menu pins and the kind and ID of the last records they opened: working data of the job, never another person''s details, forgotten after 30 days (S1-E11-42); staff copy it in by hand if the person asks'),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;
