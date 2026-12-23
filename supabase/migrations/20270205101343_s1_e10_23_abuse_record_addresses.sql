/**
 * S1-E10-23: the record of a suspected child sexual abuse image keeps two addresses for the police.
 *
 * Why: closing an account signs it out everywhere, which deletes its sessions, and with them the
 * address the police can use most (Nora, SAFETY; approved by Robert, 23 Dec 2026, 06:41 UTC; checked
 * by Laura, LEGAL, and Vera, PRIVACY). What it does:
 * - when a person confirms the image, the scrambled sign-up address and the last session's full
 *   address are copied before the ban, into a table no client can read;
 * - safeguarding staff see them through admin_abuse_image_evidence() and the evidence pack, which
 *   both log the look; no log carries an address;
 * - they go after 12 months, and so does the scrambled upload address on the record, unless a legal
 *   hold carries a police request made within that time; the rest of the record stays 5 years;
 * - they go at once when the decision is reversed; the story on reversed decisions replaces those two
 *   triggers before the switch goes on (Nora, SAFETY, 23 Dec 2026);
 * - nobody reads abuse_image_evidence directly any more: every look goes through a logged function.
 * The switch abuse_image_addresses is off until Privacy notice 1.2 (S1-E14-11) and that story are live.
 * Who calls it: admin_reject_abuse_image() and admin_close_account_for_abuse_image() (S1-E10-18),
 * run_retention_jobs() each night, and the case page (AbuseImageEvidencePanel).
 */

/* ---------- 1. The switch, the time and the police request ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description)
values ('abuse_image_addresses', false, false,
  'While on, the record of a suspected child sexual abuse image keeps the account''s scrambled sign-up address and last session address for 12 months. Turn it on only once Privacy notice 1.2 is live (S1-E10-23).')
on conflict (key) do nothing;

insert into public.settings (key, value, is_public, description)
values ('abuse_image_address_keep_months', '12'::jsonb, false,
  'Months the addresses in the record of a suspected child sexual abuse image are kept, unless the police ask for them within that time (S1-E10-23; the Privacy notice says 12).')
on conflict (key) do nothing;

-- The police request behind a legal hold: the day they asked, who and their reference. Without it a
-- hold keeps the record, but not the addresses (Privacy notice 1.2).
alter table public.abuse_image_evidence
  add column police_requested_on date,
  add column police_request_name text,
  add column police_request_reference text,
  add constraint abuse_image_evidence_police_request_whole check (
    (police_requested_on is null) = (police_request_name is null)
    and (police_requested_on is null) = (police_request_reference is null)),
  add constraint abuse_image_evidence_police_request_needs_hold check (police_requested_on is null or legal_hold),
  add constraint abuse_image_evidence_police_request_lengths check (
    char_length(coalesce(police_request_name, '')) <= 200 and char_length(coalesce(police_request_reference, '')) <= 200);

-- The record holds an address and the police officer's name, so a direct read must not go past the
-- log (Sam, SECURITY, 23 Dec 2026). No screen reads the table; the functions below do.
drop policy abuse_image_evidence_select_safeguarding on public.abuse_image_evidence;
/**
 * abuse_image_evidence_no_client: nobody reads this table directly, safeguarding staff included.
 * They read it through admin_abuse_image_evidence() and admin_build_evidence_pack(), which check the
 * permission and log the look.
 */
create policy abuse_image_evidence_no_client
  on public.abuse_image_evidence for select to authenticated using (false);
comment on policy abuse_image_evidence_no_client on public.abuse_image_evidence is
  'Allows nobody: every look must go through a function that logs it (S1-E10-23).';

/* ---------- 2. The addresses ---------- */

create table public.abuse_image_addresses (
  -- One row per record; the record's own delete takes it along.
  evidence_id uuid primary key references public.abuse_image_evidence (id) on delete cascade,
  -- The uploader, whose addresses these are.
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- The sign-up address, scrambled, and the month of its key; null when none was held.
  sign_up_ip_scrambled text,
  sign_up_ip_period text,
  -- The last used session's full address and when it was last used; null when none was held. It may
  -- not be the address the picture was uploaded from.
  session_ip inet,
  session_ip_at timestamptz,
  created_at timestamptz not null default now(),
  constraint abuse_image_addresses_sign_up_whole check ((sign_up_ip_scrambled is null) = (sign_up_ip_period is null)),
  constraint abuse_image_addresses_session_whole check ((session_ip is null) = (session_ip_at is null))
);
comment on table public.abuse_image_addresses is
  'kind: staff
The sign-up and session addresses kept for the police with a suspected abuse image''s record, for 12 months (S1-E10-23). Both null means none was held; no row means the switch was off, they are deleted or the image is not confirmed.';

create index abuse_image_addresses_user_id_idx on public.abuse_image_addresses (user_id);
create trigger abuse_image_addresses_refuse_user_id_change before update on public.abuse_image_addresses
  for each row execute function public.refuse_user_id_change();

alter table public.abuse_image_addresses enable row level security;
revoke all on public.abuse_image_addresses from public, anon, authenticated;
-- The policy below names authenticated, so the grant matches it (test 003); it lets no row through.
grant select on public.abuse_image_addresses to authenticated;
/**
 * abuse_image_addresses_no_client: nobody reads this table directly, safeguarding staff included,
 * because a direct read would not be logged. They read it through admin_abuse_image_evidence() and
 * admin_build_evidence_pack(), which check the permission and log the look.
 */
create policy abuse_image_addresses_no_client
  on public.abuse_image_addresses for select to authenticated using (false);
comment on policy abuse_image_addresses_no_client on public.abuse_image_addresses is
  'Allows nobody: every look must go through a function that logs it (S1-E10-23).';

/**
 * abuse_image_address_keep_time: how long the addresses are kept, from when the image was found.
 * Returns: the setting's months as an interval. Called by the purge and the case page's answer.
 */
create function public.abuse_image_address_keep_time()
returns interval
language sql
stable
security definer
set search_path to ''
as $$
  select make_interval(months => public.keep_setting('abuse_image_address_keep_months', 12));
$$;
revoke all on function public.abuse_image_address_keep_time() from public, anon, authenticated;
comment on function public.abuse_image_address_keep_time() is
  'Internal: how long the addresses with a suspected abuse image''s record are kept (S1-E10-23).';

/**
 * keep_abuse_image_addresses: copies the addresses we still hold about the record's account.
 * Inputs: the record. Returns nothing; a missing address never stops the record.
 * Does nothing while the switch is off or when the record already has its addresses.
 * Called by record_abuse_image_evidence() and close_account_for_abuse_image(), before the ban.
 */
create function public.keep_abuse_image_addresses(target_evidence_id uuid)
returns void
language plpgsql
security definer
set search_path to ''
as $$
declare
  found public.abuse_image_evidence;
begin
  -- Step 1: only while the switch is on.
  if not exists (select 1 from public.feature_flags where key = 'abuse_image_addresses' and is_enabled) then
    return;
  end if;
  select * into found from public.abuse_image_evidence where abuse_image_evidence.id = target_evidence_id;
  -- Step 2: the newest of each; a row with neither says "none held". A session without any date is
  -- skipped, so it can't stop the record.
  insert into public.abuse_image_addresses (evidence_id, user_id, sign_up_ip_scrambled, sign_up_ip_period,
      session_ip, session_ip_at)
  select found.id, found.user_id, sign_up.ip_scrambled, sign_up.ip_period, last_session.ip, last_session.used_at
  from (select 1) as always
  left join lateral (select sign_up_ips.ip_scrambled, sign_up_ips.ip_period from public.sign_up_ips
    where sign_up_ips.user_id = found.user_id order by sign_up_ips.ip_period desc, sign_up_ips.created_at desc limit 1) as sign_up on true
  left join lateral (select sessions.ip,
      greatest(sessions.refreshed_at at time zone 'UTC', sessions.updated_at, sessions.created_at) as used_at
    from auth.sessions where sessions.user_id = found.user_id and sessions.ip is not null
      and coalesce(sessions.updated_at, sessions.created_at) is not null
    order by used_at desc nulls last limit 1) as last_session on true
  where found.id is not null
  on conflict (evidence_id) do nothing;
end;
$$;
revoke all on function public.keep_abuse_image_addresses(uuid) from public, anon, authenticated;
comment on function public.keep_abuse_image_addresses(uuid) is
  'Internal: copies the account''s scrambled sign-up address and last session address into the record, before the ban (S1-E10-23).';

/**
 * abuse_image_addresses_of: a record's addresses, for the case page and the evidence pack.
 * Inputs: the record. Returns: the addresses, or null when there is no row (see the table comment).
 * Internal: the two callers check the safeguarding permission and log the look.
 */
create function public.abuse_image_addresses_of(target_evidence_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $$
  select jsonb_build_object(
    'signUpIpScrambled', addresses.sign_up_ip_scrambled, 'signUpIpPeriod', addresses.sign_up_ip_period,
    'sessionIp', host(addresses.session_ip), 'sessionIpAt', addresses.session_ip_at,
    'sessionIpNote', case when addresses.session_ip is not null
      then 'session address, may not be the upload address' end)
  from public.abuse_image_addresses as addresses where addresses.evidence_id = target_evidence_id;
$$;
revoke all on function public.abuse_image_addresses_of(uuid) from public, anon, authenticated;
comment on function public.abuse_image_addresses_of(uuid) is
  'Internal: a record''s addresses as JSON; its callers check the permission and log the look (S1-E10-23).';

/**
 * other_abuse_image_address_case: the case whose record holds an address for the same account, when
 * this record lacks one. The first record is made before the ban, a later one after the sessions are
 * gone. The case is named, never copied: a copy would start a new 12 months (Nora, SAFETY, 23 Dec 2026).
 * Inputs: the record. Returns: the newest such case's reference, or null.
 * Internal: the case page's answer and the evidence pack.
 */
create function public.other_abuse_image_address_case(target_evidence_id uuid)
returns text
language sql
stable
security definer
set search_path to ''
as $$
  select other.case_reference
  from public.abuse_image_evidence as evidence
  join public.abuse_image_evidence as other on other.user_id = evidence.user_id and other.id <> evidence.id
  join public.abuse_image_addresses as held on held.evidence_id = other.id
  where evidence.id = target_evidence_id
    and (held.session_ip is not null or held.sign_up_ip_scrambled is not null)
    and not exists (select 1 from public.abuse_image_addresses as own where own.evidence_id = evidence.id
      and own.session_ip is not null and own.sign_up_ip_scrambled is not null)
  order by other.reported_at desc limit 1;
$$;
revoke all on function public.other_abuse_image_address_case(uuid) from public, anon, authenticated;
comment on function public.other_abuse_image_address_case(uuid) is
  'Internal: the other case that holds an address for the same account, when this record lacks one (S1-E10-23).';

/**
 * abuse_image_addresses_held: whether a police request keeps the record's addresses past their time:
 * a legal hold with a request made within the 12 months.
 * Inputs: the record. Returns: true or false.
 * Internal: purge_abuse_image_addresses() and the case page's answer.
 */
create function public.abuse_image_addresses_held(evidence public.abuse_image_evidence)
returns boolean
language sql
stable
security definer
set search_path to ''
as $$
  select evidence.legal_hold and evidence.police_requested_on is not null
    and evidence.police_requested_on <= (evidence.reported_at + public.abuse_image_address_keep_time())::date;
$$;
revoke all on function public.abuse_image_addresses_held(public.abuse_image_evidence) from public, anon, authenticated;
comment on function public.abuse_image_addresses_held(public.abuse_image_evidence) is
  'Internal: whether a police request in time keeps a record''s addresses until the legal hold is lifted (S1-E10-23).';

/* ---------- 3. Copying them before the ban ---------- */

CREATE OR REPLACE FUNCTION public.record_abuse_image_evidence(picture public.picture_checks, found_case public.cases, found_by text, description_text text, described_by uuid) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  evidence_id uuid;
begin
  -- Step 1: the evidence row, kept 5 years (setting abuse_image_evidence_keep_years).
  insert into public.abuse_image_evidence (user_id, case_id, case_reference, picture_id, picture_kind,
      uploaded_at, source, file_sha256, uploader_ip_scrambled, uploader_ip_period, description,
      described_by_user_id, keep_until)
  values (picture.user_id, found_case.id, found_case.reference, picture.id, picture.kind, picture.created_at,
      found_by, picture.file_sha256, picture.uploader_ip_scrambled, picture.uploader_ip_period,
      btrim(description_text), described_by,
      now() + make_interval(years => public.keep_setting('abuse_image_evidence_keep_years', 5)))
  on conflict (picture_id) do update set
    description = excluded.description,
    described_by_user_id = excluded.described_by_user_id
  returning id into evidence_id;
  -- Step 2: the file is never kept, so nothing preserves it any more (replaces S1-E10-10's six months).
  update public.picture_checks set preserve_until = null where id = picture.id;
  -- Step 3: the addresses we still hold, when a person confirmed it (S1-E10-23); before any ban,
  -- which deletes the sessions.
  if found_by = 'moderator' then
    perform public.keep_abuse_image_addresses(evidence_id);
  end if;
  -- Step 4: start the storage sweep now; it lists this file at once (storage_files_to_sweep).
  perform public.run_storage_sweep();
  -- Step 5: the audit log, when a staff member decided it (a match is the check's own doing).
  if public.is_staff_session() then
    perform public.log_staff_action('safeguarding.abuse_image_evidence_kept', 'abuse_image_evidence',
      evidence_id::text, picture.user_id, btrim(description_text), null,
      jsonb_build_object('case_reference', found_case.reference, 'source', found_by,
                         'has_hash', picture.file_sha256 is not null,
                         'has_scrambled_ip', picture.uploader_ip_scrambled is not null));
  end if;
  return evidence_id;
end;
$$;

CREATE OR REPLACE FUNCTION public.close_account_for_abuse_image(found_case public.cases, note_text text, account_message text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if exists (select 1 from public.staff_roles where staff_roles.user_id = found_case.user_id)
     or (public.active_sanction(found_case.user_id, 'ban')).id is not null
     or not public.staff_may('user_sanctions', 'act') then
    return false;
  end if;
  -- The ban deletes the sessions, so the addresses are kept first. A match by the picture check is
  -- confirmed here, by the person who closes the account; a second call changes nothing (S1-E10-23).
  perform public.keep_abuse_image_addresses(abuse_image_evidence.id)
    from public.abuse_image_evidence where abuse_image_evidence.case_id = found_case.id;
  perform public.admin_apply_sanction(found_case.user_id, 'ban', null, found_case.id, note_text, null);
  perform public.hold_abuse_image_notice(found_case, null, account_message);
  return true;
end;
$$;

/* ---------- 4. Deleting them ---------- */

/**
 * purge_abuse_image_addresses: after 12 months deletes the addresses and blanks the scrambled upload
 * address on the record. Only a legal hold with a police request made within those months keeps them.
 * Returns: how many records lost an address. Called each night by purge_abuse_image_evidence().
 */
create function public.purge_abuse_image_addresses()
returns integer
language plpgsql
security definer
set search_path to ''
as $$
declare
  due_ids uuid[];
  removed_count integer;
begin
  -- Step 1: the records past the time that no police request covers.
  select coalesce(array_agg(evidence.id), '{}') into due_ids
  from public.abuse_image_evidence as evidence
  where evidence.reported_at + public.abuse_image_address_keep_time() < now()
    and (evidence.uploader_ip_scrambled is not null
      or exists (select 1 from public.abuse_image_addresses where abuse_image_addresses.evidence_id = evidence.id))
    and not public.abuse_image_addresses_held(evidence);
  -- Step 2: the addresses go; the rest of each record stays.
  delete from public.abuse_image_addresses where evidence_id = any (due_ids);
  update public.abuse_image_evidence set uploader_ip_scrambled = null, uploader_ip_period = null
    where id = any (due_ids);
  get diagnostics removed_count = row_count;
  return removed_count;
end;
$$;
revoke all on function public.purge_abuse_image_addresses() from public, anon, authenticated;
comment on function public.purge_abuse_image_addresses() is
  'Job: deletes the addresses in suspected abuse image records after 12 months, unless a police request made in that time keeps them (S1-E10-23).';

CREATE OR REPLACE FUNCTION public.purge_abuse_image_evidence() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  removed_count integer;
  addresses_removed integer := public.purge_abuse_image_addresses();
begin
  delete from public.abuse_image_evidence where keep_until < now() and not legal_hold;
  get diagnostics removed_count = row_count;
  return removed_count + addresses_removed;
end;
$$;

/**
 * drop_addresses_on_lifted_ban: a ban that came from the image's case is lifted, by an appeal or by
 * staff, so the decision is reversed and the addresses go at once.
 * Trigger on sanctions, so every way of lifting a ban is covered.
 */
create function public.drop_addresses_on_lifted_ban()
returns trigger
language plpgsql
security definer
set search_path to ''
as $$
begin
  delete from public.abuse_image_addresses using public.abuse_image_evidence as evidence
    where evidence.id = abuse_image_addresses.evidence_id and evidence.case_id = new.case_id;
  return null;
end;
$$;
revoke all on function public.drop_addresses_on_lifted_ban() from public, anon, authenticated;
comment on function public.drop_addresses_on_lifted_ban() is
  'Trigger: lifting the ban from a suspected abuse image''s case deletes the record''s addresses (S1-E10-23).';
create trigger sanctions_drop_abuse_image_addresses after update of lifted_at on public.sanctions
  for each row when (new.kind = 'ban' and old.lifted_at is null and new.lifted_at is not null)
  execute function public.drop_addresses_on_lifted_ban();

/**
 * drop_addresses_on_restored_picture: the removed picture is restored, by an appeal or by staff, so
 * the decision is reversed and the addresses go at once.
 * Trigger on moderated_items. The quick hide gives way before the record exists, so it changes nothing.
 */
create function public.drop_addresses_on_restored_picture()
returns trigger
language plpgsql
security definer
set search_path to ''
as $$
begin
  delete from public.abuse_image_addresses using public.abuse_image_evidence as evidence
    where evidence.id = abuse_image_addresses.evidence_id and evidence.picture_id = new.item_id;
  return null;
end;
$$;
revoke all on function public.drop_addresses_on_restored_picture() from public, anon, authenticated;
comment on function public.drop_addresses_on_restored_picture() is
  'Trigger: restoring a removed picture deletes its record''s addresses (S1-E10-23).';
create trigger moderated_items_drop_abuse_image_addresses after update of restored_at on public.moderated_items
  for each row when (new.item_type = 'picture' and old.restored_at is null and new.restored_at is not null)
  execute function public.drop_addresses_on_restored_picture();

/* ---------- 5. What safeguarding staff see and record ---------- */

CREATE OR REPLACE FUNCTION public.admin_abuse_image_evidence(target_case_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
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
      'policeRequest', case when evidence.police_requested_on is not null then jsonb_build_object(
        'requestedOn', evidence.police_requested_on, 'name', evidence.police_request_name,
        'reference', evidence.police_request_reference) end,
      'addressesUntil', evidence.reported_at + public.abuse_image_address_keep_time(),
      'addressesHeld', public.abuse_image_addresses_held(evidence),
      'addressesInCase', public.other_abuse_image_address_case(evidence.id),
      'addresses', public.abuse_image_addresses_of(evidence.id),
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

CREATE OR REPLACE FUNCTION public.picture_item_content(picture_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select jsonb_build_object('kind', picture_checks.kind, 'bucket', picture_checks.bucket,
      'path', picture_checks.path, 'flags', picture_checks.flags, 'uploaded_at', picture_checks.created_at,
      'checked_at', picture_checks.checked_at, 'file_sha256', picture_checks.file_sha256,
      'abuse_image_evidence', (select jsonb_build_object('source', evidence.source,
          'reported_at', evidence.reported_at, 'file_sha256', evidence.file_sha256,
          'uploader_ip_scrambled', evidence.uploader_ip_scrambled, 'uploader_ip_period', evidence.uploader_ip_period,
          'description', evidence.description, 'keep_until', evidence.keep_until,
          'legal_hold', evidence.legal_hold,
          'addresses', public.abuse_image_addresses_of(evidence.id),
          'addresses_note', 'None held here. Case ' || public.other_abuse_image_address_case(evidence.id)
            || ' holds an address for this account.')
        from public.abuse_image_evidence as evidence where evidence.picture_id = picture_checks.id))
  from public.picture_checks where picture_checks.id = picture_item_content.picture_id;
$$;

/**
 * admin_set_evidence_hold: puts a legal hold on a record, or lifts it (ADMIN-2e2b), now with the
 * police request behind it (S1-E10-23).
 * Inputs: the record, on or off, why, and optionally the day the police asked, who and their
 * reference: all three or none. Setting a hold again replaces what was recorded; lifting clears it.
 * Returns: true. Errors: 42501 without the permission; 23514 without a reason, or with the hint
 * police_request_incomplete.
 */
drop function public.admin_set_evidence_hold(uuid, boolean, text);
CREATE OR REPLACE FUNCTION public.admin_set_evidence_hold(evidence_id uuid, should_hold boolean, reason_given text,
  police_requested_on date default null, police_name text default null, police_reference text default null) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  found public.abuse_image_evidence := public.safeguarding_evidence_target(evidence_id);
  has_request boolean := police_requested_on is not null or btrim(coalesce(police_name, '')) <> ''
    or btrim(coalesce(police_reference, '')) <> '';
begin
  if btrim(coalesce(reason_given, '')) = '' or char_length(reason_given) > 1000 then
    raise exception 'Write why.' using errcode = 'check_violation';
  end if;
  -- A police request is recorded whole or not at all; only then does the hold keep the addresses.
  if has_request and (not should_hold or police_requested_on is null or police_requested_on > current_date
      or btrim(coalesce(police_name, '')) = '' or char_length(police_name) > 200
      or btrim(coalesce(police_reference, '')) = '' or char_length(police_reference) > 200) then
    raise exception 'Write who asked, their reference and the day they asked.' using errcode = 'check_violation',
      hint = 'police_request_incomplete';
  end if;
  update public.abuse_image_evidence
    set legal_hold = should_hold, legal_hold_reason = case when should_hold then btrim(reason_given) end,
      police_requested_on = admin_set_evidence_hold.police_requested_on,
      police_request_name = nullif(btrim(coalesce(police_name, '')), ''),
      police_request_reference = nullif(btrim(coalesce(police_reference, '')), '')
    where id = found.id;
  perform public.log_staff_action(
    case when should_hold then 'safeguarding.legal_hold_set' else 'safeguarding.legal_hold_lifted' end,
    'abuse_image_evidence', found.id::text, found.user_id, btrim(reason_given),
    jsonb_build_object('legal_hold', found.legal_hold), jsonb_build_object('legal_hold', should_hold, 'has_police_request', has_request));
  return true;
end;
$$;
revoke all on function public.admin_set_evidence_hold(uuid, boolean, text, date, text, text) from public, anon;
grant execute on function public.admin_set_evidence_hold(uuid, boolean, text, date, text, text) to authenticated;
comment on function public.admin_set_evidence_hold(uuid, boolean, text, date, text, text) is
  'Safeguarding staff: puts a legal hold on the evidence, with the police request behind it, or lifts it (ADMIN-2e2b, S1-E10-23).';

/* ---------- 6. Left out of the automatic data export ---------- */

CREATE OR REPLACE FUNCTION public.data_export_held_tables() RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('abuse_image_addresses', false, 'the sign-up and session addresses kept for the police with the evidence above, for 12 months; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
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
