-- open_signup_pro: anyone may join without an invitation, and the first members get Pro.
--
-- Decision: OPEN-SIGNUP (Robert, 2 Dec 2026, logged in the master plan's Decision log on 3 Dec
--   2026): the invite-only link is removed and sign-up is open. Whoever joins through an invite
--   link gets Pro for 24 months; everyone else who joins by 31 Dec 2026 gets Pro for 12 months.
--   Pro is every premium feature, with non-personalised ads still shown. No payments yet: Pro is a
--   gift with an end date, not a plan anyone pays for.
-- What it does:
--   1. switches invite_only and the waiting list off (sign-up is open); adults_only stays on
--      until the age check and parental consent are built;
--   2. three settings: the months for an invite link (24), for an early member (12) and the
--      moment early membership ends (1 Jan 2027, 00:00 Romanian time);
--   3. profiles.pro_until and profiles.pro_reason: when the person's Pro ends and why they have
--      it; only the person reads their own row (profiles_select_own), and nobody can write it
--      except these functions;
--   4. has_pro(); is_premium_writer() now answers it, so every premium feature and free limit
--      follows Pro. is_premium_reader() (the ad-free plan) stays false: Pro keeps the ads;
--   5. sign-up uses a working code from a link even while sign-up is open, ignores one that no
--      longer works, and then grants Pro (grant_sign_up_pro());
--   6. my_premium() says until when the person has Pro;
--   7. the members who already joined get the same: 24 months from the day they joined after an
--      invite link (an invite.redeemed row in the audit log), else 12 months. Staff accounts and
--      deleted accounts get nothing.
-- Who calls it: create_profile_from_sign_up() (email and social sign-up), can_use_premium(),
--   src/features/premium/api (my_premium).
-- Personal data: none new; Pro's end date and its reason are an entitlement, kept and deleted
--   with the profile.

/* ---------- 1. Sign-up is open ---------- */

update public.feature_flags set is_enabled = false, updated_at = now()
where key in ('invite_only', 'waitlist');

/* ---------- 2. How long Pro lasts ---------- */

insert into public.settings (key, value, is_public, description) values
  ('pro_months_invite_link', '24'::jsonb, false,
   'Months of Pro for a person who joins through an invite link (OPEN-SIGNUP; Robert, 2 Dec 2026).'),
  ('pro_months_early_member', '12'::jsonb, false,
   'Months of Pro for anyone who joins before pro_early_member_until (OPEN-SIGNUP; Robert, 2 Dec 2026).'),
  ('pro_early_member_until', '"2027-01-01T00:00:00+02:00"'::jsonb, false,
   'Sign-ups before this moment get pro_months_early_member of Pro: the end of 31 Dec 2026, Romanian time (OPEN-SIGNUP; Robert, 2 Dec 2026).')
on conflict (key) do nothing;

/* ---------- 3. Who has Pro, until when ---------- */

alter table public.profiles
  add column pro_until timestamptz,
  add column pro_reason text,
  add constraint profiles_pro_reason_known
    check (pro_reason is null or pro_reason in ('invite_link', 'early_member')),
  add constraint profiles_pro_reason_with_end
    check ((pro_until is null) = (pro_reason is null));

comment on column public.profiles.pro_until is
  'When this member''s free Pro ends; null for no Pro. Pro is every premium feature, with ads (OPEN-SIGNUP; Robert, 2 Dec 2026).';
comment on column public.profiles.pro_reason is
  'Why the member has Pro: invite_link (24 months) or early_member (joined by 31 Dec 2026, 12 months) (OPEN-SIGNUP).';

/* ---------- 4. Pro and premium ---------- */

/**
 * has_pro: whether the signed-in member has Pro now.
 *
 * Inputs: none (the signed-in member). Returns: true while their pro_until is in the future;
 *   false when signed out. Errors: none.
 * Where it fits: is_premium_writer(), and through it can_use_premium() and the free limits.
 */
create function public.has_pro()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where profiles.id = (select auth.uid()) and profiles.pro_until > now()
  );
$$;
revoke all on function public.has_pro() from public;
comment on function public.has_pro() is
  'Internal: true while the signed-in member''s free Pro lasts (OPEN-SIGNUP; Robert, 2 Dec 2026).';

/**
 * is_premium_writer: true when the signed-in writer may use every premium writing feature. Paid
 * plans don't exist yet, so today that means Pro (OPEN-SIGNUP); the plans story adds paid plans
 * here and nothing else changes.
 * Inputs: none (the signed-in writer). Returns: has_pro(). Internal: can_use_premium().
 */
create or replace function public.is_premium_writer()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Pro is every feature (OPEN-SIGNUP); a signed-out visitor never has it.
  select public.has_pro();
$$;
comment on function public.is_premium_writer() is
  'Internal: true when the signed-in writer has premium features: today that is Pro (PREMIUM-1, OPEN-SIGNUP).';

/**
 * is_premium_reader: true when the signed-in reader pays to read without ads. Nobody does yet:
 * Pro keeps non-personalised ads (Robert, 2 Dec 2026), so Pro doesn't count here.
 * Inputs: none. Returns: false. Internal: ads_are_barred().
 */
create or replace function public.is_premium_reader()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- No ad-free plan yet, and Pro shows ads (OPEN-SIGNUP). A signed-out visitor never is.
  select auth.uid() is not null and false;
$$;
comment on function public.is_premium_reader() is
  'Internal: true when the signed-in reader pays to read without ads; false for everyone until the ad-free plan exists, Pro included (WIDE-3, OPEN-SIGNUP).';

/* ---------- 5. Sign-up ---------- */

/**
 * use_sign_up_invite_if_working: uses the code from an invite or class link while sign-up is
 * open, when the code still works.
 *
 * Inputs: the code (may be null or empty) and the new account. Returns: true when the code was
 *   used (a place taken, the class joined, invite.redeemed logged), false when there was no code
 *   or it no longer works. Errors: none: when two people race for the last place, the one who
 *   loses signs up without it.
 * Where it fits: create_profile_from_sign_up() step 5, once invite_only is off.
 */
create function public.use_sign_up_invite_if_working(code text, new_user_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: no code, or one that ended: sign-up goes on without it (nobody needs one now).
  if nullif(btrim(coalesce(code, '')), '') is null or public.check_invite(code) <> 'valid' then
    return false;
  end if;
  -- Step 2: the code works, so it is used the way it always was.
  begin
    perform public.use_sign_up_invite(code, new_user_id);
  exception when check_violation then
    -- Step 3: someone took the last place a moment ago; that part is undone and sign-up goes on.
    return false;
  end;
  return true;
end;
$$;
revoke all on function public.use_sign_up_invite_if_working(text, uuid) from public;
comment on function public.use_sign_up_invite_if_working(text, uuid) is
  'Internal: while sign-up is open, uses a working code from a link and ignores one that ended (OPEN-SIGNUP).';

/**
 * grant_sign_up_pro: gives a new member their free Pro.
 *
 * Inputs: the new account, already made in this transaction. Returns: nothing.
 * Rule (OPEN-SIGNUP; Robert, 2 Dec 2026): a member who joined through an invite link (their
 *   invite.redeemed row, written in step 5 of sign-up) gets pro_months_invite_link months; anyone
 *   else who joins before pro_early_member_until gets pro_months_early_member months; later
 *   sign-ups without an invite get none.
 * Errors: none. Where it fits: create_profile_from_sign_up() step 5b.
 */
create function public.grant_sign_up_pro(new_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  used_invite boolean;
  months integer;
  reason text;
begin
  -- Step 1: did the account come in through an invite or class link?
  used_invite := exists (
    select 1 from public.audit_log
    where audit_log.user_id = new_user_id and audit_log.action = 'invite.redeemed'
  );
  -- Step 2: how much Pro that earns, if any.
  if used_invite then
    months := coalesce(public.setting_value('pro_months_invite_link') #>> '{}', '24')::integer;
    reason := 'invite_link';
  elsif now() < coalesce(public.setting_value('pro_early_member_until') #>> '{}',
                         '2027-01-01T00:00:00+02:00')::timestamptz then
    months := coalesce(public.setting_value('pro_months_early_member') #>> '{}', '12')::integer;
    reason := 'early_member';
  else
    return;
  end if;
  -- Step 3: the end date, counted from today.
  update public.profiles
  set pro_until = now() + make_interval(months => months), pro_reason = reason
  where profiles.id = new_user_id;
end;
$$;
revoke all on function public.grant_sign_up_pro(uuid) from public;
comment on function public.grant_sign_up_pro(uuid) is
  'Internal: 24 months of Pro after an invite link, else 12 months for a sign-up by 31 Dec 2026 (OPEN-SIGNUP; Robert, 2 Dec 2026).';

/**
 * create_profile_from_sign_up: as before (S1-E2-01, 02, 04, 10, S1-E11-17, IDEAS-3c,
 * INVITE-MARKET, S1-E2-07c), with step 5 using a working code while sign-up is open and step 5b
 * giving the new member their Pro (OPEN-SIGNUP).
 */
create or replace function public.create_profile_from_sign_up(new_user_id uuid, sign_up_data jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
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

  -- Step 5: the waiting list (WAITLIST-1), else the invite while sign-up is by invitation only
  -- (S1-E11-17), after the profile so the invite's audit row can name the new account. A class
  -- link counts too, and joins the class (IDEAS-3c). INVITE-MARKET: a working invite that let the
  -- person in from a closed market is always used, so it takes one of its places. OPEN-SIGNUP
  -- (Robert, 2 Dec 2026): with sign-up open, a working code from a link is still used (it joins
  -- a class, and an invite link earns 24 months of Pro), and a code that no longer works is
  -- ignored, because nobody needs one to join.
  if waits_for_market then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data - 'invite_code');
  elsif public.is_feature_enabled('waitlist') then
    perform public.join_waitlist_at_sign_up(new_user_id, sign_up_data);
  elsif public.is_feature_enabled('invite_only') or invite_skips_market then
    perform public.use_sign_up_invite(sign_up_data ->> 'invite_code', new_user_id);
  else
    perform public.use_sign_up_invite_if_working(sign_up_data ->> 'invite_code', new_user_id);
  end if;

  -- Step 5b: Pro for the first members (OPEN-SIGNUP; Robert, 2 Dec 2026): 24 months after an
  -- invite link, else 12 months for anyone who joins by 31 Dec 2026.
  perform public.grant_sign_up_pro(new_user_id);

  -- Step 6: which terms and privacy notice the person accepted, and when (Q15).
  perform public.record_sign_up_consent(new_user_id, 'terms', sign_up_data ->> 'accepted_terms_version_id');
  perform public.record_sign_up_consent(new_user_id, 'privacy', sign_up_data ->> 'accepted_privacy_version_id');

  -- Step 7: the scrambled IP, and a moderator's case if it matches an account banned in the
  -- last 30 days (part f2). Never a refusal: schools share addresses, so a person decides.
  perform public.record_sign_up_ips(new_user_id, sign_up_data ->> 'signup_ip');
end;
$$;
comment on function public.create_profile_from_sign_up(uuid, jsonb) is
  'Internal: the sign-up rules and the new profile and consents, then the scrambled IP and the returning-user check (S1-E2-01, 02, 04, 10, S1-E11-17; shared since S1-E2-09; ADMIN-2 part f2; class codes IDEAS-3c; an invite lets in from a closed market, INVITE-MARKET; open sign-up and Pro, OPEN-SIGNUP).';

/* ---------- 6. What the member sees ---------- */

/**
 * my_premium: as before (PREMIUM-1), plus proUntil, when the member's free Pro ends (null for
 * none), and proReason (invite_link or early_member), so Settings can say so.
 * Inputs: none (the signed-in member). Errors: insufficient_privilege when signed out.
 */
create or replace function public.my_premium()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  pro record;
begin
  -- Step 1: signed in.
  if auth.uid() is null then
    raise exception 'Sign in to see premium.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the member's Pro, while it lasts.
  select profiles.pro_until, profiles.pro_reason into pro
  from public.profiles where profiles.id = (select auth.uid()) and profiles.pro_until > now();
  -- Step 3: the answer.
  return jsonb_build_object(
    'openToAll', coalesce((public.setting_value('premium_open_to_all'))::boolean, false),
    'features', jsonb_build_object(
      'atlas_series', public.can_use_premium('atlas_series'),
      'atlas_pdf', public.can_use_premium('atlas_pdf'),
      'story_stats_deep', public.can_use_premium('story_stats_deep'),
      'atlas_unlimited', public.can_use_premium('atlas_unlimited')),
    'freeLimits', public.setting_value('premium_free_limits'),
    'proUntil', pro.pro_until,
    'proReason', pro.pro_reason);
end;
$$;

/* ---------- 7. The members who joined already ---------- */

-- Step 1: after an invite or class link, 24 months from the day they joined.
update public.profiles
set pro_until = profiles.created_at + interval '24 months', pro_reason = 'invite_link'
where profiles.deleted_at is null
  and not profiles.is_staff_account
  and exists (select 1 from public.audit_log
              where audit_log.user_id = profiles.id and audit_log.action = 'invite.redeemed');

-- Step 2: everyone else who joined by 31 Dec 2026, 12 months from the day they joined.
update public.profiles
set pro_until = profiles.created_at + interval '12 months', pro_reason = 'early_member'
where profiles.deleted_at is null
  and not profiles.is_staff_account
  and profiles.pro_until is null
  and profiles.created_at < '2027-01-01T00:00:00+02:00'::timestamptz;
