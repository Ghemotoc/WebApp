-- S1-E2-07c: staff accounts on the staff domain (Robert, 1 Dec 2026; ADR 0015, "Update,
-- 1 December 2026"; architecture 1.8.1 and 1.8.3).
--
-- What it adds:
--   - Staff sign in with Google on any address of the staff domain (the Vault secret
--     staff_email_domain, set at GO-LIVE). The first sign-in makes a staff account:
--     finish_staff_sign_in() creates its profile with the username <first name> plus the staff
--     ending (the setting staff_handle_suffix, …_s1_e2_07c_staff_handle_suffix.sql) and no
--     year of birth (profiles.is_staff_account), and the front end sends it to /staff.
--   - A staff address can't sign up on the main site (handle_new_auth_user(),
--     create_profile_from_sign_up()); the sign-up form asks is_staff_email() first.
--   - View-only by default: an account on the staff domain with no role sees only the areas
--     without personal data (staff_default_view_areas()); the owner or an admin grants more, area
--     by area, through roles and custom roles (staff_may(), is_staff()).
--   - Read-only on the main site: account_state() says 'staff_account' for it, so every write
--     policy refuses; report_item() refuses every staff account too.
--   - Members can't message a staff account (can_message()), and no member username may end in
--     the staff ending (check_handle(), the setting staff_handle_suffix).
-- Who calls it: SocialReturnPage (finish_staff_sign_in), the sign-up form (is_staff_email) and
--   every function and policy that already asks account_state(), staff_may() or is_staff().
-- Rules:
--   - With no staff domain set (local development, the seed, March) nothing here changes
--     anything: is_staff_email() is false for every address (S1-E2-07a).
--   - Staff accounts store no year of birth: they aren't members (CLAUDE.md rule 5, least data).

/* ---------- 1. (The staff ending is the setting staff_handle_suffix, added just before.) ---------- */

/* ---------- 2. Staff accounts have no year of birth ---------- */

alter table public.profiles
  add column is_staff_account boolean not null default false;
comment on column public.profiles.is_staff_account is
  'True for an account made by the staff sign-in (finish_staff_sign_in(), S1-E2-07c): it has no year of birth and never acts as a member.';

-- A member's profile still needs a year of birth while it is live (S1-E2-02); a staff account
-- doesn't, because it is never a reader or writer.
alter table public.profiles drop constraint profiles_birth_year_while_live;
alter table public.profiles add constraint profiles_birth_year_while_live
  check (birth_year is not null or deleted_at is not null or is_staff_account);

/* ---------- 3. Who is staff by address ---------- */

/**
 * is_staff_email: whether an email address is on the staff domain.
 *
 * Inputs: email, any spelling (spaces and capitals are forgiven).
 * Returns: true only when a staff domain is set and the address ends in "@" plus it; false for
 *   null and whenever no domain is set (S1-E2-07a, March).
 * Errors: none.
 * Where it fits: the sign-up form asks it before sending (so it can say "sign in on the staff
 *   site" in plain words), and the sign-up trigger and is_staff_domain_account() rely on it.
 *   The domain itself is no secret: staff addresses are published.
 */
create function public.is_staff_email(email text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    right(lower(trim(email)), length(public.staff_email_domain()) + 1) = '@' || public.staff_email_domain(),
    false);
$$;
comment on function public.is_staff_email(text) is
  'Whether an address is on the staff domain (the Vault secret staff_email_domain); false when none is set (S1-E2-07c).';
revoke all on function public.is_staff_email(text) from public;
grant execute on function public.is_staff_email(text) to anon, authenticated;

/**
 * is_staff_domain_account: whether an account belongs to staff by its address.
 *
 * Inputs: account_id, a user ID.
 * Returns: true for a live profile made by the staff sign-in, or one whose sign-in address is on
 *   the staff domain; false otherwise, and for null.
 * Errors: none.
 * Where it fits: account_state() (read-only on the main site), is_staff() and staff_may() (the
 *   view-only default) and is_staff_account().
 */
create function public.is_staff_domain_account(account_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    join auth.users on users.id = profiles.id
    where profiles.id = account_id
      and profiles.deleted_at is null
      and (profiles.is_staff_account or public.is_staff_email(users.email))
  );
$$;
comment on function public.is_staff_domain_account(uuid) is
  'Internal: whether an account is staff by its address or was made by the staff sign-in (S1-E2-07c).';
revoke all on function public.is_staff_domain_account(uuid) from public, anon, authenticated;

/**
 * is_staff_account: whether an account is a staff account of any kind.
 *
 * Inputs: account_id, a user ID.
 * Returns: true when the account holds a built-in staff role or is staff by its address.
 * Errors: none.
 * Where it fits: can_message() (members can't message staff) and report_item() (staff don't
 *   report on the main site), Robert, 1 Dec 2026.
 */
create function public.is_staff_account(account_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.staff_roles where staff_roles.user_id = account_id)
    or public.is_staff_domain_account(account_id);
$$;
comment on function public.is_staff_account(uuid) is
  'Internal: whether an account holds a staff role or is staff by its address (S1-E2-07c).';
revoke all on function public.is_staff_account(uuid) from public, anon, authenticated;

/**
 * staff_default_view_areas: the areas every account on the staff domain may view without a role.
 *
 * Inputs: none.
 * Returns: the area names. They hold no personal data: Users, moderation and reports,
 *   safeguarding, appeals, moderator mail, support, data requests, schools and teacher checks and
 *   the audit log are left out, as are the other areas that list people (stories with their
 *   writers' IDs, invites, the waiting list, logs, on call, roles).
 * Errors: none.
 * Where it fits: staff_may(). Robert, 1 Dec 2026, decision card 10:16 UTC: "View-only, no
 *   personal data"; the owner or an admin grants more area by area.
 */
create function public.staff_default_view_areas()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['classics', 'contests', 'featured', 'guides', 'interface_text', 'landing_pages',
    'metrics', 'safety_contacts', 'settings', 'sponsors', 'website_cms'];
$$;
comment on function public.staff_default_view_areas() is
  'Internal: the areas without personal data that staff-domain accounts view by default (S1-E2-07c).';
revoke all on function public.staff_default_view_areas() from public, anon, authenticated;

/**
 * ends_with_staff_suffix: whether a username ends in the staff ending, look-alikes included.
 *
 * Inputs: candidate, a username.
 * Returns: true when its look-alike form (username_skeleton(), so "0" for "o" counts) ends in the
 *   skeleton of the setting staff_handle_suffix; false when the setting is empty.
 * Errors: none.
 * Where it fits: check_handle(), so every way of choosing a username refuses it for a member.
 */
create function public.ends_with_staff_suffix(candidate text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  suffix text := public.username_skeleton(coalesce(public.setting_value('staff_handle_suffix') #>> '{}', ''));
begin
  if suffix = '' or candidate is null then
    return false;
  end if;
  return right(public.username_skeleton(candidate), char_length(suffix)) = suffix;
end;
$$;
comment on function public.ends_with_staff_suffix(text) is
  'Internal: whether a username ends in the staff ending (setting staff_handle_suffix), look-alikes included (S1-E2-07c).';
revoke all on function public.ends_with_staff_suffix(text) from public, anon, authenticated;

/* ---------- 4. The staff account's first sign-in ---------- */

/**
 * staff_handle_for: the username a new staff account gets.
 *
 * Inputs: email, the staff address (robert@… or robert.stanescu@…).
 * Returns: the first name (the address before the first ".", "_", "-" or "+", letters and digits
 *   only, at most 20 characters) plus the staff ending; a number goes before the ending when the
 *   name is taken (robert2 plus the ending). Robert, 1 Dec 2026, 10:28 UTC: first name plus the
 *   staff ending.
 * Errors: none.
 * Where it fits: finish_staff_sign_in().
 */
create function public.staff_handle_for(email text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  suffix text := coalesce(public.setting_value('staff_handle_suffix') #>> '{}', '');
  first_name text;
  candidate text;
  attempt integer := 1;
begin
  -- Step 1: the first name from the address, plain letters and digits only.
  first_name := regexp_replace(lower(split_part(email, '@', 1)), '[._+-].*$', '');
  first_name := left(regexp_replace(first_name, '[^a-z0-9]', '', 'g'), 20);
  if char_length(first_name) < 2 then
    first_name := 'staff';
  end if;

  -- Step 2: the first free name, compared by look-alike form as every username is.
  candidate := first_name || suffix;
  while exists (select 1 from public.profiles
                where profiles.handle_skeleton = public.username_skeleton(candidate)) loop
    attempt := attempt + 1;
    candidate := first_name || attempt::text || suffix;
  end loop;
  return candidate;
end;
$$;
comment on function public.staff_handle_for(text) is
  'Internal: a new staff account''s username, first name plus the staff ending (S1-E2-07c).';
revoke all on function public.staff_handle_for(text) from public, anon, authenticated;

/**
 * finish_staff_sign_in: makes or recognises the staff account behind a Google sign-in.
 *
 * Inputs: none; the caller is the person who just came back from Google.
 * Returns: 'staff' when the account is a staff account (made now on the first sign-in, with its
 *   username and no year of birth), 'not_staff' otherwise, so the member flow goes on.
 * Errors: insufficient_privilege (42501) when nobody is signed in.
 * Where it fits: SocialReturnPage → socialReturn.ts → here, before any member sign-up step; on
 *   'staff' the page goes to /staff (Robert, 1 Dec 2026: staff go straight to the staff site).
 *   A new account needs a Google Workspace account of the staff domain (has_workspace_account(),
 *   S1-E2-07b), so a personal Gmail can't become staff by its address alone.
 */
create function public.finish_staff_sign_in()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  domain text := public.staff_email_domain();
  address text;
  new_handle text;
begin
  -- Step 1: signed in.
  if caller is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege';
  end if;

  -- Step 2: an account that already has a profile: staff or not, nothing to make.
  if exists (select 1 from public.profiles where profiles.id = caller) then
    return case when public.is_staff_domain_account(caller) then 'staff' else 'not_staff' end;
  end if;

  -- Step 3: a new account becomes staff only through a Workspace account of the staff domain.
  if domain is null or not public.has_workspace_account(caller, domain) then
    return 'not_staff';
  end if;

  -- Step 4: the profile: a username, no year of birth, signed up today, nothing else asked.
  select users.email into address from auth.users where users.id = caller;
  new_handle := public.staff_handle_for(address);
  insert into public.profiles (id, is_staff_account, handle, locale, onboarded_at)
  values (caller, true, new_handle, 'en', now());

  -- Step 5: in the account's own history, like any username (S1-E2-04).
  perform public.log_account_change(caller, 'profile.staff_account_created',
    null, jsonb_build_object('handle', new_handle));
  return 'staff';
end;
$$;
comment on function public.finish_staff_sign_in() is
  'Makes or recognises the staff account behind a Google Workspace sign-in on the staff domain; says staff or not_staff (S1-E2-07c).';
revoke all on function public.finish_staff_sign_in() from public;
grant execute on function public.finish_staff_sign_in() to authenticated;

/* ---------- 5. The existing rules, each with its new step ---------- */
-- The functions below are their current text with one step added, marked S1-E2-07c.

CREATE OR REPLACE FUNCTION public.is_staff(required_role staff_role DEFAULT NULL::staff_role)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1
    from public.staff_roles
    join public.profiles on profiles.id = staff_roles.user_id
    where staff_roles.user_id = (select auth.uid())
      and profiles.deleted_at is null
      and (required_role is null or staff_roles.role = required_role)
  )
  or (
    required_role is null
    and exists (
      select 1
      from public.staff_custom_role_holders as holders
      join public.staff_custom_roles as custom_roles
        on custom_roles.id = holders.custom_role_id and custom_roles.deleted_at is null
      join public.profiles on profiles.id = holders.user_id and profiles.deleted_at is null
      where holders.user_id = (select auth.uid())
    )
  )
  -- An account on the staff domain is staff with no role at all (S1-E2-07c): it gets the
  -- view-only default areas in staff_may() and nothing else.
  or (required_role is null and public.is_staff_domain_account((select auth.uid())));
$function$;

CREATE OR REPLACE FUNCTION public.staff_may(target_area text, wanted_access text DEFAULT 'act'::text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select public.is_staff_session() and (
    exists (
      select 1
      from public.staff_roles as roles
      join public.profiles on profiles.id = roles.user_id and profiles.deleted_at is null
      join public.staff_role_areas as areas on areas.role = roles.role
      where roles.user_id = (select auth.uid())
        and areas.area = target_area
        and (wanted_access = 'view' or areas.access = 'act')
        and (
          areas.required_permission is null
          or exists (
            select 1 from public.staff_permissions as permissions
            where permissions.user_id = roles.user_id
              and permissions.permission = areas.required_permission
          )
        )
    )
    or (
      target_area not in ('safeguarding', 'removal_orders', 'open_market')
      and exists (
        select 1
        from public.staff_custom_role_holders as holders
        join public.staff_custom_roles as custom_roles
          on custom_roles.id = holders.custom_role_id and custom_roles.deleted_at is null
        join public.staff_custom_role_areas as custom_areas
          on custom_areas.custom_role_id = custom_roles.id
        join public.profiles on profiles.id = holders.user_id and profiles.deleted_at is null
        where holders.user_id = (select auth.uid())
          and custom_areas.area = target_area
          and (wanted_access = 'view' or custom_areas.access = 'act')
      )
    )
    -- The default for every account on the staff domain: view-only, and only in areas without
    -- personal data (Robert, 1 Dec 2026, decision card 10:16 UTC; S1-E2-07c).
    or (
      wanted_access = 'view'
      and target_area = any (public.staff_default_view_areas())
      and public.is_staff_domain_account((select auth.uid()))
    )
  );
$function$;

CREATE OR REPLACE FUNCTION public.account_state(target_user_id uuid)
 RETURNS account_status
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  profile_row public.profiles;
  email_confirmed_on timestamptz;
  band public.age_band;
  adults_only boolean := public.is_feature_enabled('adults_only');
begin
  -- Step 1: no live profile, no account.
  select * into profile_row from public.profiles where profiles.id = target_user_id;
  if not found or profile_row.deleted_at is not null then
    return 'deleted';
  end if;

  -- Step 2: the email must be confirmed (S1-E2-01).
  select users.email_confirmed_at into email_confirmed_on
  from auth.users where users.id = target_user_id;
  if email_confirmed_on is null then
    return 'email_unconfirmed';
  end if;

  -- Step 3: a ban or a suspension stops every write (S1-E10-06; DSA art. 23).
  if (public.active_sanction(target_user_id, 'ban')).id is not null then
    return 'banned';
  end if;
  if (public.active_sanction(target_user_id, 'suspension')).id is not null then
    return 'suspended';
  end if;

  -- Step 4: a staff account never writes as a member; a writer account stays separate (Q14a).
  -- An account on the staff domain counts too, role or not: on the main site it only reads
  -- (Robert, 1 Dec 2026; S1-E2-07c).
  if exists (select 1 from public.staff_roles where staff_roles.user_id = target_user_id)
     or public.is_staff_domain_account(target_user_id) then
    return 'staff_account';
  end if;

  -- Step 4b: still waiting for a place (WAITLIST-1).
  if public.is_on_waitlist(target_user_id) then
    return 'waitlisted';
  end if;

  -- Step 5: the age rules (S1-E2-02, S1-E2-08), the age check before a parent is asked.
  if profile_row.age_check_result = 'failed' then
    return 'age_check_failed';
  end if;
  band := public.age_band_from_birth(
    profile_row.birth_year,
    profile_row.birth_month,
    profile_row.age_check_result,
    (now() at time zone 'Europe/Bucharest')::date
  );
  if band = 'under_13' or (adults_only and band <> '18_plus') then
    return 'minor_not_admitted';
  end if;
  if profile_row.age_check_result = 'pending' and not (adults_only and band = '18_plus') then
    return 'age_check_pending';
  end if;

  -- Step 6: below the age the country's rule sets, a parent's or guardian's yes (S1-E2-03,
  -- MARKETS-1; GDPR art. 8 and local equivalents), after any grace the rules gave.
  if public.needs_country_consent(target_user_id)
     and coalesce(profile_row.consent_grace_until, '-infinity') <= now() then
    return 'awaiting_parental_consent';
  end if;

  -- Step 7: a username, so what the person writes can be shown with a name (S1-E2-04).
  if profile_row.handle is null then
    return 'handle_missing';
  end if;

  -- Step 8: a new important version of the terms or privacy notice must be accepted (S1-E14-01).
  if public.needs_legal_acceptance(target_user_id) then
    return 'legal_acceptance_required';
  end if;

  return 'active';
end;
$function$;

CREATE OR REPLACE FUNCTION public.can_message(sender_id uuid, recipient_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  sender public.profiles;
  recipient public.profiles;
  audience public.message_audience;
begin
  -- Step 1: two different people, both with a live profile.
  if sender_id is null or recipient_id is null or sender_id = recipient_id then
    return false;
  end if;
  select * into sender from public.profiles where id = sender_id and deleted_at is null;
  select * into recipient from public.profiles where id = recipient_id and deleted_at is null;
  if sender.id is null or recipient.id is null then
    return false;
  end if;
  -- Step 1b: nobody messages a staff account (Robert, 1 Dec 2026, 10:28 UTC; S1-E2-07c).
  if public.is_staff_account(recipient_id) then
    return false;
  end if;
  -- Step 2: only an active member starts a conversation (the account gate, architecture 1.7.8).
  if public.account_state(sender_id) <> 'active' then
    return false;
  end if;
  -- Step 3: a block either way ends it (S1-E5-05).
  if exists (select 1 from public.blocks
             where (blocks.user_id = sender_id and blocks.blocked_user_id = recipient_id)
                or (blocks.user_id = recipient_id and blocks.blocked_user_id = sender_id)) then
    return false;
  end if;
  -- Step 4: the age rules (Q6, Q13).
  if not public.ages_allow_messages(sender, recipient) then
    return false;
  end if;
  -- Step 5: the recipient's own setting.
  audience := public.message_audience_of(recipient);
  if audience = 'nobody' then
    return false;
  end if;
  if audience = 'people_i_follow' then
    return exists (select 1 from public.follows_users
                   where follows_users.user_id = recipient_id and follows_users.followed_user_id = sender_id);
  end if;
  return true;
end;
$function$;

CREATE OR REPLACE FUNCTION public.report_item(item_type reportable_type, item_reference text, reason report_reason, details text DEFAULT NULL::text, copy_details jsonb DEFAULT NULL::jsonb)
 RETURNS TABLE(report_reference text, received_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
  -- Step 1b: a paused reporter waits (S1-E10-06, Q83).
  pause := public.active_sanction(reporter_id, 'reporting_pause');
  if pause.id is not null then
    raise exception 'Your reporting is paused until %.', pause.ends_at using errcode = 'object_not_in_prerequisite_state';
  end if;
  -- Step 2: the item, and whose it is; never one's own.
  select * into item from public.reportable_item_owner(item_type, item_reference);
  if item.owner_user_id = reporter_id then
    raise exception 'You can''t report your own %.', item_type using errcode = 'check_violation';
  end if;
  -- Step 3: the same report twice within a day gives the same reference.
  select * into existing from public.reports
    where reports.user_id = reporter_id and reports.item_type = report_item.item_type
      and reports.item_id = item.item_id and reports.created_at > now() - interval '24 hours'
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
$function$;

CREATE OR REPLACE FUNCTION public.check_handle(candidate text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller_id uuid := (select auth.uid());
  word_outcome text;
begin
  -- Step 1: length in characters (code points), the same count the form uses.
  if coalesce(char_length(candidate), 0) < 3 then
    return 'too_short';
  end if;
  if char_length(candidate) > 30 then
    return 'too_long';
  end if;
  -- Step 2: characters used to fake names, then spaces (a username is one word).
  if public.has_invisible_characters(candidate) then
    return 'invisible_characters';
  end if;
  if candidate ~ '[[:space:]\u00A0\u2000-\u200A\u202F\u205F\u3000]' then
    return 'spaces';
  end if;
  -- Step 2b: the staff ending (the setting staff_handle_suffix) belongs to
  -- staff accounts only, look-alikes included; the word elsewhere in a name is fine (Robert,
  -- 1 Dec 2026, 10:29 UTC; S1-E2-07c). No moderator approval lifts it.
  if public.ends_with_staff_suffix(candidate) then
    return 'looks_like_staff';
  end if;
  -- Step 3: staff, brand and swearwords, unless a moderator approved this exact name.
  word_outcome := public.name_word_check(caller_id, 'handle', candidate);
  if word_outcome <> 'ok' then
    return word_outcome;
  end if;
  -- Step 4: someone else's name that looks the same.
  if exists (
    select 1 from public.profiles
    where profiles.handle_skeleton = public.username_skeleton(candidate)
      and profiles.id is distinct from caller_id
  ) then
    return 'taken';
  end if;
  return 'ok';
end;
$function$;

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  -- Step 1: the seed personas are created by supabase/seed.sql, with their own profiles.
  if coalesce((new.raw_app_meta_data ->> 'seed_persona')::boolean, false) then
    return new;
  end if;

  -- Step 2: a banned account's email can't come back (S1-E10-06; DSA art. 23), whatever +tag or
  -- Gmail dots it is written with (part f1).
  if public.is_email_banned(new.email) then
    raise exception 'This email address can''t be used to sign up.' using errcode = 'check_violation';
  end if;

  -- Step 2b: nor can a throwaway address (part f1; brief section 6).
  if not public.email_domain_allowed(new.email) then
    raise exception 'This email address can''t be used to sign up: it is a throwaway address.'
      using errcode = 'check_violation', hint = 'disposable_email';
  end if;

  -- Step 2c: an address on the staff domain never signs up on the main site; it signs in with
  -- Google on the staff site, which makes its staff account (Robert, 1 Dec 2026; S1-E2-07c).
  if public.is_staff_email(new.email)
     and coalesce(new.raw_app_meta_data ->> 'provider', '') <> 'google' then
    raise exception 'Staff addresses can''t sign up here: sign in with Google on the staff site.'
      using errcode = 'check_violation', hint = 'staff_email';
  end if;

  -- Step 3: a provider account waits for its answers (finish_social_sign_up()), or, on the staff
  -- domain, for finish_staff_sign_in().
  if public.is_social_provider(new.raw_app_meta_data ->> 'provider') then
    return new;
  end if;

  -- Step 4: a password or link sign-up is checked now, and refused as a whole if a rule says no.
  perform public.create_profile_from_sign_up(new.id, coalesce(new.raw_user_meta_data, '{}'::jsonb));
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.create_profile_from_sign_up(new_user_id uuid, sign_up_data jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  chosen_locale text := sign_up_data ->> 'locale';
  place jsonb := public.sign_up_country(sign_up_data);
  birth_year smallint;
  birth_month smallint;
  country text;
  chosen_handle text;
  outcome text;
  waits_for_market boolean := false;
  invite_skips_market boolean := false;
begin
  -- Step 0: a staff address never becomes a member account (Robert, 1 Dec 2026; S1-E2-07c).
  if public.is_staff_email((select users.email from auth.users where users.id = new_user_id)) then
    raise exception 'Sign-up refused by the staff rules: staff sign in on the staff site.'
      using errcode = 'check_violation';
  end if;

  -- Step 1: the year (and month) of birth, and the product's own age rules (S1-E2-02).
  birth_year := public.sign_up_birth_year(sign_up_data);
  birth_month := public.sign_up_birth_month(sign_up_data, birth_year);
  outcome := public.sign_up_age_outcome(birth_year, birth_month);
  if outcome <> 'ok' then
    raise exception 'Sign-up refused by the age rules: %.', outcome using errcode = 'check_violation';
  end if;

  -- Step 2: the country: the person's own answer, else the connection's (S1-E2-10), and its rules.
  -- INVITE-MARKET (Robert, 26 Nov 2026): a working invite lets the person in from a country that
  -- isn't open yet; the country's own age rule still applies. Otherwise (MARKETS-2b) a closed or
  -- unknown market waits on the list while it is on.
  country := coalesce(place ->> 'country', public.verified_signup_country(sign_up_data ->> 'signup_context'));
  outcome := public.sign_up_market_outcome(country, birth_year, birth_month, place ->> 'region');
  if outcome = 'market_closed' and public.invite_opens_closed_market(sign_up_data ->> 'invite_code') then
    invite_skips_market := true;
    outcome := public.closed_market_age_outcome(country, birth_year, birth_month, place ->> 'region');
  end if;
  if outcome = 'market_closed' and public.is_feature_enabled('waitlist') then
    waits_for_market := true;
  elsif outcome <> 'ok' then
    raise exception 'Sign-up refused by the market rules: %.', outcome using errcode = 'check_violation';
  end if;

  -- Step 3: the username (S1-E2-04).
  chosen_handle := public.sign_up_handle(sign_up_data);

  -- Step 4: the profile, with the form's language, the country (and region) and the username.
  insert into public.profiles (id, birth_year, birth_month, locale, country_code, legal_region_code,
    country_chosen_at, handle)
  values (
    new_user_id,
    birth_year,
    birth_month,
    -- MARKETS-2a: any open interface language (sv, da, nb once staff open them), else Romanian.
    case when public.is_open_interface_language(chosen_locale) then chosen_locale else 'ro' end,
    country,
    place ->> 'region',
    case when place ->> 'country' is not null then now() end,
    chosen_handle
  );

  -- Step 5: the waiting list (WAITLIST-1), else the invite while the test is invite only
  -- (S1-E11-17), after the profile so the invite's audit row can name the new account. A class
  -- link counts too, and joins the class (IDEAS-3c). MARKETS-2b: without a working invite, from a
  -- closed market a code doesn't skip the queue. INVITE-MARKET: a working invite that let the
  -- person in from a closed market is always used, so it takes one of its places.
  if waits_for_market then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data - 'invite_code');
  elsif public.is_feature_enabled('waitlist') then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data);
  elsif public.is_feature_enabled('invite_only') or invite_skips_market then
    perform public.use_sign_up_invite(sign_up_data ->> 'invite_code', new_user_id);
  end if;

  -- Step 6: which terms and privacy notice the person accepted, and when (Q15).
  perform public.record_sign_up_consent(new_user_id, 'terms', sign_up_data ->> 'accepted_terms_version_id');
  perform public.record_sign_up_consent(new_user_id, 'privacy', sign_up_data ->> 'accepted_privacy_version_id');

  -- Step 7: the scrambled IP, and a moderator's case if it matches an account banned in the
  -- last 30 days (part f2). Never a refusal: schools share addresses, so a person decides.
  perform public.record_sign_up_ips(new_user_id, sign_up_data ->> 'signup_ip');
end;
$function$;

CREATE OR REPLACE FUNCTION public.sign_up_rule_of(message text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case
    when message like '%age rules%' then 'age'
    when message like '%market rules%' then 'market'
    when message like '%username%' or message like '%profiles_handle%' then 'username'
    when message like '%invit%' then 'invite'
    when message like '%staff rules%' then 'staff'
    else 'terms'
  end;
$function$;


/*
 * age_band(): the signed-in user's age group, now 18 or over for a staff account.
 * Why: a staff account stores no year of birth (staff accounts are for adults at work), so it
 * would read as 'unknown' and be shown only All ages stories on the main site; staff read the
 * main site as adults (Robert, 1 Dec 2026, decision card "Yes, count staff as 18+").
 * Inputs: none (the caller's session). Returns: the age_band; 'unknown' when signed out.
 * Flow: every rating policy and under-18 protection reads it (architecture 1.7.8).
 */
CREATE OR REPLACE FUNCTION public.age_band()
 RETURNS public.age_band
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    -- Step 1: a staff account (a staff role or the staff domain) reads as an adult.
    when (select auth.uid()) is not null and public.is_staff_account((select auth.uid()))
      then '18_plus'::public.age_band
    -- Step 2: anyone else: the group from the year of birth and the age check, unknown if signed out.
    else coalesce(
      (
        select public.age_band_from_birth(
          profiles.birth_year,
          profiles.birth_month,
          profiles.age_check_result,
          (now() at time zone 'Europe/Bucharest')::date
        )
        from public.profiles
        where profiles.id = (select auth.uid()) and profiles.deleted_at is null
      ),
      'unknown'
    )
  end;
$function$;

comment on function public.age_band() is
  'The signed-in user''s age group; 18_plus for a staff account, unknown when signed out (architecture 1.7.8; Robert, 1 Dec 2026).';
