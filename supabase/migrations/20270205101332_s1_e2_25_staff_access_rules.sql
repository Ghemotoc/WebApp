/**
 * S1-E2-25 (STAFF-RULES-1): clearer rules for staff access and the staff log.
 *
 * Why: Robert's own rule is that staff powers come only with the company sign-in (17 Oct 2026,
 * Q30; 1 Dec 2026, S1-E2-07c) and that every look at a private document is logged first
 * (architecture 1.8.3). These rules now hold in the database for every route, not only for the
 * staff pages (GDPR art. 5(2) and 32).
 *
 * What changes:
 * 1. Company sign-in: is_workspace_login() names the one login that counts. A staff account takes
 *    no other outside login from now on. Behind the switch staff_company_login_only (off), a
 *    staff session also needs an account with no other outside login connected.
 * 2. Staff session: a session that was ended no longer counts, even while its token lasts, and
 *    disconnecting an outside login ends a staff account's sessions.
 * 3. Private documents: staff read a proof of age or a Teacher badge proof for five minutes after
 *    the staff log holds the opening, as data request files already work (S1-E11-09).
 * 4. Staff accounts: only the owner changes, signs out or sanctions a staff account.
 * 5. The staff log is written only by the database's own functions.
 *
 * Who calls these: every staff rule through is_staff_session() and staff_may(); Storage's read
 * rules; the account actions on /staff/users; Supabase Auth when a login is connected.
 * Test: supabase/tests/database/598-staff-access-rules.test.sql. Runbook:
 * docs/runbooks/staff-sign-in.md.
 */

/* ---------- 1. The company sign-in ---------- */

-- Off: Robert switches it on once no staff account has another login connected (the runbook has
-- the check). Not public: only staff screens list it.
insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('staff_company_login_only', false, false,
   'Staff powers need an account with no outside login except the company Google login. Check docs/runbooks/staff-sign-in.md before switching it on (S1-E2-25).')
on conflict (key) do nothing;

/**
 * is_workspace_login: is this login a Google Workspace login on the staff domain?
 * Inputs: provider_name and login_data, as Supabase Auth keeps them in auth.identities; domain,
 *   the staff domain in lower case.
 * Returns: true for Google with that Workspace domain (the hd claim) and a verified email on it.
 * Raises: nothing. Internal: has_workspace_account(), has_other_outside_login() and
 *   guard_identity_link().
 */
create function public.is_workspace_login(provider_name text, login_data jsonb, domain text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(
    provider_name = 'google'
    and lower(coalesce(login_data ->> 'hd', login_data -> 'custom_claims' ->> 'hd', '')) = domain
    and right(lower(coalesce(login_data ->> 'email', '')), length(domain) + 1) = '@' || domain
    and coalesce(login_data ->> 'email_verified', 'false') = 'true',
    false);
$$;
comment on function public.is_workspace_login(text, jsonb, text) is
  'Internal: true for a Google Workspace login on the staff domain (S1-E2-25).';
revoke execute on function public.is_workspace_login(text, jsonb, text) from public, anon, authenticated;

/**
 * has_workspace_account: does the account have a Google Workspace login on the staff domain?
 * Inputs: account_id; domain, in lower case. Returns: boolean. Raises: nothing. Internal.
 * Same rule as before (S1-E2-07b), now read from is_workspace_login().
 */
create or replace function public.has_workspace_account(account_id uuid, domain text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.identities
    where identities.user_id = account_id
      and public.is_workspace_login(identities.provider, identities.identity_data, domain)
  );
$$;

/**
 * has_other_outside_login: does the account have an outside login that is not the company one?
 * Inputs: account_id; domain, in lower case.
 * Returns: true when any provider login other than a Workspace login on the domain is connected.
 *   An email login is not an outside login: its sessions never count for staff anyway.
 * Raises: nothing. Internal: workspace_sign_in_holds().
 */
create function public.has_other_outside_login(account_id uuid, domain text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.identities
    where identities.user_id = account_id
      and identities.provider not in ('email', 'phone')
      and not public.is_workspace_login(identities.provider, identities.identity_data, domain)
  );
$$;
comment on function public.has_other_outside_login(uuid, text) is
  'Internal: true when an account has an outside login other than the company one (S1-E2-25).';
revoke execute on function public.has_other_outside_login(uuid, text) from public, anon, authenticated;

/**
 * workspace_sign_in_holds: did the caller sign in the way staff must?
 * Inputs: none (the caller's token). Returns: boolean. Raises: nothing.
 * Internal: is_staff_session() and my_staff_sign_in().
 */
create or replace function public.workspace_sign_in_holds()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  domain text := public.staff_email_domain();
begin
  -- Step 1: no domain yet means the March rule: any staff session counts.
  if domain is null then
    return true;
  end if;
  -- Step 2: this session must come from a provider sign-in, not a password or a link.
  if not coalesce(auth.jwt() -> 'amr', '[]'::jsonb) @> '[{"method": "oauth"}]'::jsonb then
    return false;
  end if;
  -- Step 3: the account must be linked to a Workspace account of the staff domain.
  if not public.has_workspace_account((select auth.uid()), domain) then
    return false;
  end if;
  -- Step 4: a staff account has one outside login, the company Google login (S1-E2-25; off until
  -- Robert switches it on).
  return not public.is_feature_enabled('staff_company_login_only')
    or not public.has_other_outside_login((select auth.uid()), domain);
end;
$$;

/**
 * is_any_staff_account: is this account staff in any way?
 * Input: account_id. Returns: true with a built-in role, a live custom role (CMS-2a) or an address
 *   on the staff domain (S1-E2-07c). Raises: nothing.
 * Internal: guard_identity_link(), require_account_action_allowed() and admin_apply_sanction().
 */
create function public.is_any_staff_account(account_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.staff_roles where staff_roles.user_id = account_id)
    or exists (
      select 1 from public.staff_custom_role_holders as holders
      join public.staff_custom_roles as custom_roles
        on custom_roles.id = holders.custom_role_id and custom_roles.deleted_at is null
      where holders.user_id = account_id)
    or public.is_staff_domain_account(account_id);
$$;
comment on function public.is_any_staff_account(uuid) is
  'Internal: true for an account with a staff role, a custom role or an address on the staff domain (S1-E2-25).';
revoke execute on function public.is_any_staff_account(uuid) from public, anon, authenticated;

/**
 * guard_identity_link: trigger on auth.identities. A provider joins an account that is already set
 * up when the person asked for it from Settings in the last ten minutes (S1-E2-09), or, since
 * SOCIAL-3, when the provider verified the same email the account confirmed. A staff account takes
 * only the company login (S1-E2-25).
 * Returns: the row. Errors: check_violation staff_login_only or identity_link_not_requested.
 */
create or replace function public.guard_identity_link()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  used_request uuid;
  domain text := public.staff_email_domain();
begin
  -- Step 1: a brand-new account, or a password or passkey identity: nothing to guard.
  if not public.is_social_provider(new.provider) or not public.account_set_up_before_now(new.user_id) then
    return new;
  end if;
  -- Step 2: once the staff domain is set, a staff account takes only the company login.
  if domain is not null and public.is_any_staff_account(new.user_id)
     and not public.is_workspace_login(new.provider, new.identity_data, domain) then
    raise exception 'staff_login_only: a staff account uses only the company Google login.'
      using errcode = 'check_violation';
  end if;
  -- Step 3: a request from Settings is used up when there is one, as before.
  delete from public.identity_link_requests
  where identity_link_requests.user_id = new.user_id
    and identity_link_requests.provider = new.provider
    and identity_link_requests.expires_at > now()
  returning identity_link_requests.id into used_request;
  if used_request is not null then
    return new;
  end if;
  -- Step 4: no request: the same verified email joins on its own (Robert, 12 Dec 2026).
  if public.provider_email_verified_for_link(new.provider, new.user_id, new.identity_data) then
    return new;
  end if;
  raise exception 'identity_link_not_requested: log in the usual way and connect % in Settings.', new.provider
    using errcode = 'check_violation';
end;
$$;
comment on function public.guard_identity_link() is
  'Trigger on auth.identities: a provider joins an existing account when asked for from Settings, or when it verified the same confirmed email; a staff account takes only the company login (S1-E2-09, SOCIAL-3, S1-E2-25).';

/**
 * end_sessions_after_disconnect: trigger on auth.identities. When a staff account disconnects an
 * outside login, every session of the account ends, so each one starts with a login it still has.
 * Members keep their sessions, as before.
 * Trigger: after delete on auth.identities. Returns: null (an after trigger). Raises: nothing.
 */
create function public.end_sessions_after_disconnect()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- An email or phone login is not an outside login: a password change has its own rules.
  if old.provider not in ('email', 'phone') and public.is_any_staff_account(old.user_id) then
    perform public.sign_out_everywhere(old.user_id);
  end if;
  return null;
end;
$$;
comment on function public.end_sessions_after_disconnect() is
  'Trigger on auth.identities: a staff account that disconnects an outside login is signed out everywhere (S1-E2-25).';
revoke execute on function public.end_sessions_after_disconnect() from public, anon, authenticated;

create trigger end_sessions_after_disconnect
  after delete on auth.identities
  for each row execute function public.end_sessions_after_disconnect();

/* ---------- 2. The staff session ---------- */

/**
 * staff_session_is_current: is the caller's session still open and young enough for staff?
 * Inputs: none (the session_id in the caller's token). Raises: nothing. Internal.
 * Returns: true while Supabase Auth still has the session and it is younger than the setting
 *   staff_session_hours; false once it was ended (S1-E2-25). A token without a session_id counts
 *   as before: Supabase Auth never issues one ("Session is required to issue access token",
 *   supabase/auth internal/tokens/service.go), only the database tests write such claims.
 */
create function public.staff_session_is_current()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.jwt() ->> 'session_id') is null
    or coalesce(
      public.staff_session_started_at()
        > now() - make_interval(hours => coalesce(public.setting_value('staff_session_hours'), '12')::text::integer),
      false);
$$;
comment on function public.staff_session_is_current() is
  'Internal: true while the caller''s session exists and is younger than staff_session_hours (S1-E2-25).';
revoke execute on function public.staff_session_is_current() from public, anon, authenticated;

/**
 * is_staff_session: may this session use staff powers?
 * Inputs: none. Returns: true for a staff account whose session is current and that signed in the
 *   way staff must. Raises: nothing.
 * Where it fits: staff_may() and every staff policy.
 */
create or replace function public.is_staff_session()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_staff()
    and public.staff_session_is_current()
    and public.workspace_sign_in_holds();
$$;
comment on function public.is_staff_session() is
  'True when the session may use staff powers: a staff role, a session that is still open and younger than staff_session_hours (S1-E11-01, S1-E2-25) and, once the Vault secret staff_email_domain is set, a Google Workspace sign-in on that domain (S1-E2-07b). Every staff rule reaches it through staff_may().';

/**
 * my_staff_session_ended: does the caller hold a staff role in a session that no longer counts?
 * Inputs: none. Returns: true when the session is too old or was ended, so the page can ask the
 *   person to sign in again. Raises: nothing.
 * Who calls it: the admin shell (DASH-1). The same tests as is_staff_session(), with the session
 *   test turned round.
 */
create or replace function public.my_staff_session_ended()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_staff()
    and public.workspace_sign_in_holds()
    and not public.staff_session_is_current();
$$;
comment on function public.my_staff_session_ended() is
  'For the admin shell: true when the caller holds a staff role but their session was ended or is older than staff_session_hours, so the page can ask them to sign in again (DASH-1, S1-E2-25).';

/* ---------- 3. Private documents open after the staff log ---------- */

/**
 * staff_opened_recently: did the caller log opening this item in the last five minutes?
 * Inputs: opening, the action in the staff log; item_type and item_id, as the log keeps them.
 * Returns: boolean. Raises: nothing. Internal: the two functions below. Five minutes is the time
 *   data request files use (S1-E11-09).
 */
create function public.staff_opened_recently(opening text, item_type text, item_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.audit_log
    where audit_log.target_type = item_type
      and audit_log.target_id = item_id::text
      and audit_log.action = opening
      and audit_log.user_id = (select auth.uid())
      and audit_log.created_at > now() - interval '5 minutes');
$$;
comment on function public.staff_opened_recently(text, text, uuid) is
  'Internal: true when the caller logged opening this item in the last five minutes (S1-E2-25).';
revoke execute on function public.staff_opened_recently(text, text, uuid) from public, anon, authenticated;

/**
 * age_proof_open_allowed: may this staff member read this proof of age now?
 * Input: file_name, the file's random name in the age-proofs bucket.
 * Returns: true for staff who handle accounts, five minutes after admin_open_age_proof() logged
 *   that they opened this file. Raises: nothing.
 * Where it fits: policy age_proofs_select_staff.
 */
create function public.age_proof_open_allowed(file_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.staff_may('users', 'act') and exists (
    select 1 from public.age_proof_files
    where age_proof_files.object_name = file_name
      and public.staff_opened_recently('sensitive_read.age_proof_opened', 'age_proof_files', age_proof_files.id));
$$;
comment on function public.age_proof_open_allowed(text) is
  'True for staff who logged opening this proof of age in the last five minutes (S1-E2-25).';
revoke execute on function public.age_proof_open_allowed(text) from public, anon;
grant execute on function public.age_proof_open_allowed(text) to authenticated;

/**
 * teacher_proof_open_allowed: may this staff member read this Teacher badge proof now?
 * Input: file_name, the file's random name in the teacher-proofs bucket.
 * Returns: true for staff with Schools access, five minutes after admin_open_teacher_proof()
 *   logged that they opened it. Raises: nothing.
 * Where it fits: policy teacher_proofs_select_staff.
 */
create function public.teacher_proof_open_allowed(file_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.staff_may('schools', 'act') and exists (
    select 1 from public.teacher_checks
    where teacher_checks.proof_path = file_name
      and public.staff_opened_recently('sensitive_read.teacher_proof_opened', 'teacher_checks', teacher_checks.id));
$$;
comment on function public.teacher_proof_open_allowed(text) is
  'True for staff who logged opening this Teacher badge proof in the last five minutes (S1-E2-25).';
revoke execute on function public.teacher_proof_open_allowed(text) from public, anon;
grant execute on function public.teacher_proof_open_allowed(text) to authenticated;

/**
 * Policy age_proofs_select_staff: staff who handle accounts read one proof for five minutes after
 * the log holds the opening. Why: they decide the manual age check, and every look is logged
 * first. Storage needs this rule to delete a file too, so the page logs an opening before it
 * deletes (src/features/staff/api/ageProofs.ts).
 */
drop policy age_proofs_select_staff on storage.objects;
create policy age_proofs_select_staff
  on storage.objects for select to authenticated
  using (bucket_id = 'age-proofs' and public.age_proof_open_allowed(name));
comment on policy age_proofs_select_staff on storage.objects is
  'Allows staff who handle accounts to read a proof of age for five minutes after logging it (DIDIT-1b, S1-E2-25).';

/**
 * Policy teacher_proofs_select_staff: staff with Schools access read one proof for five minutes
 * after the log holds the opening. Why: they decide the request, and every look is logged first.
 * Storage needs this rule to delete a file too (src/features/staff/api/teacherChecks.ts).
 */
drop policy teacher_proofs_select_staff on storage.objects;
create policy teacher_proofs_select_staff
  on storage.objects for select to authenticated
  using (bucket_id = 'teacher-proofs' and public.teacher_proof_open_allowed(name));
comment on policy teacher_proofs_select_staff on storage.objects is
  'Allows staff with Schools access to read a Teacher badge proof for five minutes after logging it (S1-E2-11, S1-E2-25).';

/* ---------- 4. Staff accounts are the owner's to change ---------- */

/**
 * require_account_action_allowed: the checks every action on an account shares.
 * Inputs: target_user_id, the account; reason_given, for the staff log.
 * Returns: nothing. Errors: insufficient_privilege with hint not_allowed (the role), own_account
 *   or staff_account (only the owner acts on a staff account, S1-E2-25); check_violation with
 *   hint reason_missing or no_such_account.
 * Internal: resetting a pen name, changing details, dates of birth, signing out everywhere.
 */
create or replace function public.require_account_action_allowed(target_user_id uuid, reason_given text)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only an owner, admin or moderator can act on an account.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if target_user_id = (select auth.uid()) then
    raise exception 'Use Settings for your own account.'
      using errcode = 'insufficient_privilege', hint = 'own_account';
  end if;
  if public.is_any_staff_account(target_user_id) and not public.is_staff('owner') then
    raise exception 'Only the owner can act on a staff account.'
      using errcode = 'insufficient_privilege', hint = 'staff_account';
  end if;
  if btrim(coalesce(reason_given, '')) = '' then
    raise exception 'Write a reason. It goes to the audit log.'
      using errcode = 'check_violation', hint = 'reason_missing';
  end if;
  if not exists (select 1 from public.profiles where profiles.id = target_user_id and profiles.deleted_at is null) then
    raise exception 'There is no such account.' using errcode = 'check_violation', hint = 'no_such_account';
  end if;
end;
$$;

/**
 * admin_apply_sanction: warns, suspends, bans or pauses the reports of an account (S1-E10-06). As
 * before, plus: only the owner sanctions a staff account without a built-in role (S1-E2-25).
 * Inputs: the account, the kind, days (for a suspension), the case it comes from, the staff note
 *   and the message to the person. Returns: the sanction's ID.
 * Errors: insufficient_privilege (role, or hint staff_account); check_violation (a built-in staff
 *   role, no note, or a live sanction of that kind).
 * Where it fits: case decisions and api/userManagement.ts → here → issue_statement_of_reasons().
 */
create or replace function public.admin_apply_sanction(
  target_user_id uuid,
  wanted_kind public.sanction_kind,
  days integer default null,
  source_case_id uuid default null,
  note_text text default null,
  message_to_person text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_sanction public.sanctions;
  target_email text;
  hash text;
begin
  -- Step 1: may act, and never on a staff account (staff powers are removed first, S1-E2-07a).
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only moderation staff can apply a sanction.' using errcode = 'insufficient_privilege';
  end if;
  if exists (select 1 from public.staff_roles where staff_roles.user_id = target_user_id) then
    raise exception 'A staff account can''t be sanctioned; remove its role first.' using errcode = 'check_violation';
  end if;
  -- A custom role or a staff address with no role: only the owner (S1-E2-25).
  if public.is_any_staff_account(target_user_id) and not public.is_staff('owner') then
    raise exception 'Only the owner can act on a staff account.'
      using errcode = 'insufficient_privilege', hint = 'staff_account';
  end if;
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write a note with the sanction.' using errcode = 'check_violation';
  end if;
  -- Step 2: one live sanction of a kind at a time (a warning is only a record, so any number).
  if wanted_kind <> 'warning' and (public.active_sanction(target_user_id, wanted_kind)).id is not null then
    raise exception 'This account already has a live % .', wanted_kind using errcode = 'check_violation';
  end if;
  -- Step 3: the row.
  insert into public.sanctions (user_id, kind, case_id, applied_by_user_id, note, ends_at)
  values (target_user_id, wanted_kind, source_case_id, (select auth.uid()), btrim(note_text),
          public.sanction_end(wanted_kind, days))
  returning * into new_sanction;
  -- Step 4: a ban reaches Supabase Auth, ends every session and blocks the email (Q7, Q8).
  if wanted_kind = 'ban' then
    update auth.users set banned_until = now() + interval '100 years' where users.id = target_user_id
      returning users.email into target_email;
    perform public.sign_out_everywhere(target_user_id);
    hash := public.banned_email_hash(target_email);
    if hash is not null then
      insert into public.banned_email_hashes (email_hash, sanction_id) values (hash, new_sanction.id)
        on conflict (email_hash) do nothing;
    end if;
  end if;
  -- Step 5: the audit row, in the same transaction.
  perform public.log_staff_action(
    'sanction.applied', 'sanctions', new_sanction.id::text, target_user_id, btrim(note_text),
    null,
    jsonb_build_object('kind', wanted_kind, 'ends_at', new_sanction.ends_at, 'case_id', source_case_id,
                       'email_blocked', hash is not null)
  );
  -- Step 6: outside a case, the statement of reasons (S1-E10-04); a case sends its own.
  if source_case_id is null then
    perform public.issue_statement_of_reasons(target_user_id,
      case wanted_kind when 'warning' then 'warn' when 'suspension' then 'suspend'
        when 'ban' then 'ban' else 'reporting_pause' end::public.statement_action,
      'terms', 'community_rules', message_to_person,
      jsonb_build_object('sanction_id', new_sanction.id, 'item_type', 'profile', 'item_id', target_user_id,
        'restriction_ends_at', new_sanction.ends_at));
  end if;
  return new_sanction.id;
end;
$$;

/* ---------- 5. The staff log ---------- */

-- Only the database's own functions write to the staff log. They run with their owner's rights, so
-- they keep working; a signed-in person can no longer call these two directly.
revoke execute on function public.log_staff_action(text, text, text, uuid, text, jsonb, jsonb)
  from public, anon, authenticated;
revoke execute on function public.log_sensitive_read(text, text, text, uuid)
  from public, anon, authenticated;
