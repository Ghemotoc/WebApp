-- REGION-1: sign-up records the province or state of the connection again, so the regions with
-- their own age rules (Quebec, Florida, Georgia, Mississippi, Tennessee) apply (child-safety bug
-- found by the legal review, 22 Dec 2026).
--
-- What was wrong: since AUD-2 (12 Dec 2026) the sign-up form sends no country or region. The
-- country comes from the connection's signed token, but the region was still read from the form
-- alone, so it was always empty and only the country's own ages applied: a 13-year-old in Quebec
-- skipped the parent's consent (14) and Florida's refusal under 14 never ran.
-- What it changes:
-- 1. country_age_rules gets a 'ZZ' region for Canada and the US: "province or state not known",
--    with the strictest ages of that country's regions. Staff can edit them like any other rule.
-- 2. verified_signup_region() reads the signed region token from /api/signup-context, and
--    sign_up_region() decides what an account keeps: a region with its own rule, 'ZZ' when the
--    region can't be read in a country that has such regions, or '' (nothing kept).
-- 3. create_profile_from_sign_up() uses it, and drop_sign_up_sketch() also keeps the region token
--    out of the login's stored sign-up data.
-- 4. erase_closed_account() clears the region with the country.
-- 5. Staff can correct the region: the member detail 'country' now also takes a region after a dash
--    ("CA-QC"; "CA-ZZ" for not known; "CA" alone for a province without its own rule), and
--    admin_member_details() shows the one on the account.
-- Existing accounts are not changed.
-- Who calls it: handle_new_auth_user() and finish_social_sign_up(), as before, and the staff
-- account page (Users › Member details).
-- Tests: supabase/tests/database/565-region1-sign-up-region.test.sql.

/* ---------- 1. The rules for "province or state not known" ---------- */

-- Each age is the strictest of that country's rows in …_markets1_02_country_age_rules_seed.sql:
-- the US 14 to join (Florida) and a parent below 18 (Mississippi, Tennessee); Canada a parent
-- below 14 (Quebec).
insert into public.country_age_rules (country_code, region_code, name, region_name, minimum_age,
  parental_consent_below, signup_blocked_below, legal_basis, source, date_checked, confidence, status, notes)
values
  ('US', 'ZZ', 'United States: state not known', 'State not known', 13, 18, 14,
   'Strictest of the state rules (Florida, Mississippi, Tennessee)', 'the state rows of this table',
   '2026-12-22', 'medium', 'to_verify', 'Used when the connection doesn''t show the state. Keep it as strict as the strictest state.'),
  ('CA', 'ZZ', 'Canada: province not known', 'Province not known', 13, 14, null,
   'Strictest of the province rules (Quebec)', 'the province rows of this table',
   '2026-12-22', 'medium', 'to_verify', 'Used when the connection doesn''t show the province. Keep it as strict as the strictest province.')
on conflict (country_code, region_code) do nothing;

/* ---------- 2. The region of the connection ---------- */

/**
 * verified_signup_region: the province or state in a genuine region token.
 *
 * Inputs: the token ("r1.<country>.<region>.<seconds>.<signature>", server/signup-context.ts) and
 *   the country the sign-up uses; a token for another country counts for nothing.
 * Returns: the region code, or null when the token is missing, older than 10 minutes, forged or
 *   for another country. Raises nothing.
 * Where it fits: sign_up_region().
 */
create function public.verified_signup_region(token text, country_code text)
returns text
language plpgsql stable security definer
set search_path = ''
as $$
declare
  parts text[] := string_to_array(coalesce(token, ''), '.');
  secret text;
  issued_at bigint;
  now_seconds bigint := extract(epoch from now())::bigint;
begin
  -- Step 1: the shape: version, country, region, time in seconds, 64-character signature.
  if array_length(parts, 1) is distinct from 5 or parts[1] <> 'r1'
    or parts[2] is distinct from verified_signup_region.country_code
    or parts[3] !~ '^[A-Z0-9]{1,3}$' or parts[3] = 'ZZ'
    or parts[4] !~ '^\d{1,12}$' or parts[5] !~ '^[0-9a-f]{64}$' then
    return null;
  end if;
  -- Step 2: at most 10 minutes old, like the country token (S1-E2-10).
  issued_at := parts[4]::bigint;
  if issued_at < now_seconds - 600 or issued_at > now_seconds + 60 then
    return null;
  end if;
  -- Step 3: the signature, with the secret from Vault; without the secret nothing is trusted.
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'signup_context_secret';
  if secret is null or secret = '' then
    return null;
  end if;
  if encode(extensions.hmac(array_to_string(parts[1:4], '.'), secret, 'sha256'), 'hex') <> parts[5] then
    return null;
  end if;
  return parts[3];
end;
$$;

comment on function public.verified_signup_region(text, text) is
  'Internal: the province or state in a genuine region token at most 10 minutes old, for that country, else null (REGION-1).';

revoke all on function public.verified_signup_region(text, text) from public, anon, authenticated;

/**
 * sign_up_region: the region a new account keeps, so its own age rule applies.
 *
 * Inputs: the sign-up's country (or null) and the region token.
 * Returns: the region code when that region has its own age rule; '' when it has none (nothing is
 *   kept, GDPR art. 5(1)(c)); 'ZZ' when the region can't be read and the country has a "not known"
 *   rule, so the strictest ages apply. Raises nothing.
 * Where it fits: create_profile_from_sign_up(), before the country's age rules.
 */
create function public.sign_up_region(country_code text, region_token text)
returns text
language plpgsql stable security definer
set search_path = ''
as $$
declare
  region text := coalesce(public.verified_signup_region(region_token, country_code), 'ZZ');
begin
  -- Only a region with a rule of its own is kept, the "not known" one included.
  if exists (select 1 from public.country_age_rules as rules
             where rules.country_code = sign_up_region.country_code and rules.region_code = region) then
    return region;
  end if;
  return '';
end;
$$;

comment on function public.sign_up_region(text, text) is
  'Internal: the region a new account keeps: one with its own age rule, ZZ (strictest) when it can''t be read, else empty (REGION-1).';

revoke all on function public.sign_up_region(text, text) from public, anon, authenticated;

/* ---------- 3. The sign-up ---------- */

/**
 * create_profile_from_sign_up: the sign-up rules, then the new profile and its consents.
 *
 * Inputs: the new account's ID and the sign-up data (src/features/auth/api/signUp.ts).
 * Returns nothing. Raises check_violation with the rule's name when a rule refuses the sign-up.
 * What changed (REGION-1): the region comes from the connection's signed token through
 *   sign_up_region(), and Step 8 removes that token. Everything else is as in OPEN-SIGNUP and DOB-1.
 */
create or replace function public.create_profile_from_sign_up(new_user_id uuid, sign_up_data jsonb)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  chosen_locale text := sign_up_data ->> 'locale';
  place jsonb := public.sign_up_country(sign_up_data);
  birth record;
  country text;
  region text;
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

  -- Step 1: the date of birth (DOB-1; the year and month while its rules are off) and the
  -- product's own age rules (S1-E2-02).
  select * into birth from public.sign_up_age(sign_up_data);

  -- Step 2: the country: the person's own answer, else the connection's (S1-E2-10), and its rules.
  -- DOB-1 (Robert, 10 Dec 2026): sign-up from the UK, Australia and Brazil waits for the age check.
  -- INVITE-MARKET (Robert, 26 Nov 2026): a working invite lets the person in from a country that
  -- isn't open yet; the country's own age rule still applies. Otherwise (MARKETS-2b) a closed or
  -- unknown market waits on the list while it is on.
  country := coalesce(place ->> 'country', public.verified_signup_country(sign_up_data ->> 'signup_context'));
  -- REGION-1: the province or state of the connection, so a region's own ages apply (Quebec,
  -- Florida); 'ZZ', the strictest ages of the country, when it can't be read there.
  region := coalesce(nullif(place ->> 'region', ''),
    public.sign_up_region(country, sign_up_data ->> 'signup_region'));
  if public.is_age_check_country_closed(country) then
    raise exception 'Sign-up refused by the market rules: age_check_country_closed.'
      using errcode = 'check_violation';
  end if;
  outcome := public.sign_up_market_outcome_for_age(country, birth.age, region);
  if outcome = 'market_closed' and public.invite_opens_closed_market(sign_up_data ->> 'invite_code') then
    invite_skips_market := true;
    outcome := public.closed_market_age_outcome_for_age(country, birth.age, region);
  end if;
  if outcome = 'market_closed' and public.is_feature_enabled('waitlist') then
    waits_for_market := true;
  elsif outcome <> 'ok' then
    raise exception 'Sign-up refused by the market rules: %.', outcome using errcode = 'check_violation';
  end if;

  -- Step 3: the username (S1-E2-04).
  chosen_handle := public.sign_up_handle(sign_up_data);

  -- Step 4: the profile, with the date (or year) of birth, the form's language, the country (and
  -- region) and the username.
  insert into public.profiles (id, birth_date, birth_year, birth_month, locale, country_code,
    legal_region_code, country_chosen_at, handle)
  values (
    new_user_id,
    birth.birth_date,
    birth.birth_year,
    birth.birth_month,
    -- MARKETS-2a: any open interface language (sv, da, nb once staff open them), else Romanian.
    case when public.is_open_interface_language(chosen_locale) then chosen_locale else 'ro' end,
    country,
    region,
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

  -- Step 8: the region token leaves the login's sign-up data (GDPR art. 5(1)(c)): a province or
  -- state without its own ages is never kept (REGION-1). auth_users_drop_sign_up_sketch cleans
  -- the copy Supabase Auth writes back.
  update auth.users set raw_user_meta_data = users.raw_user_meta_data - 'signup_region'
  where users.id = new_user_id and users.raw_user_meta_data ? 'signup_region';
end;
$$;

/**
 * drop_sign_up_sketch: trigger before every update of auth.users that takes the home page sketch
 * (KEEPIT-1) and the region token (REGION-1) out of the sign-up data.
 * Why: Supabase Auth writes the metadata back from its own copy right after the insert, and again
 * when the email is confirmed, which would put them back.
 * Inputs: the row being written. Returns it without the two keys. Errors: none.
 */
create or replace function public.drop_sign_up_sketch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.raw_user_meta_data ?| array['sketch', 'signup_region'] then
    new.raw_user_meta_data := new.raw_user_meta_data - array['sketch', 'signup_region'];
  end if;
  return new;
end;
$$;

comment on function public.drop_sign_up_sketch() is
  'Internal trigger on auth.users: takes the home page sketch and the region token out of every later write of the sign-up data, because Supabase Auth writes its own copy back after the insert (KEEPIT-1, REGION-1).';

/* ---------- 4. A deleted account keeps no region ---------- */

/**
 * erase_closed_account: empties a closed account's profile and login (S1-E13-03).
 * What changed (REGION-1): legal_region_code is cleared with the country, now that sign-up fills it.
 * Inputs: the account's ID. Returns nothing. Raises nothing.
 */
create or replace function public.erase_closed_account(target_user_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: the profile: deleted, with its personal details gone (the date of birth included).
  update public.profiles
  set deleted_at = coalesce(profiles.deleted_at, now()), birth_date = null, birth_year = null, birth_month = null,
      age_checked_at = null, age_check_method = null, pen_name = null, pen_name_changed_at = null,
      bio = '', headline = '', website_url = null, birthday_month = null, region_code = null, country_code = null,
      legal_region_code = '',
      shows_online_status = false, last_active_at = null, marketing_email_opt_in = false,
      teacher_badge_since = null, messages_from = null, profile_visible_to = null
  where profiles.id = target_user_id;
  -- Step 2: the login: no email, no password, no passkeys, no way back in.
  delete from auth.refresh_tokens where refresh_tokens.user_id = target_user_id::text;
  delete from auth.sessions where sessions.user_id = target_user_id;
  delete from auth.identities where identities.user_id = target_user_id;
  delete from auth.webauthn_credentials where webauthn_credentials.user_id = target_user_id;
  update auth.users
  set email = target_user_id::text || '@deleted.invalid', encrypted_password = '',
      raw_user_meta_data = '{}'::jsonb, phone = null, banned_until = now() + interval '100 years'
  where users.id = target_user_id;
end;
$$;

/* ---------- 5. Staff correct the province or state ---------- */

/**
 * current_member_detail: one account detail's value as a staff change record keeps it (ADMIN-EDIT).
 * What changed (REGION-1): the country carries its region ("CA-QC"), so a corrected region is a
 * real change and the audit log shows both.
 * Inputs: the profile row and the detail's name. Returns the value or null. Errors: none.
 */
create or replace function public.current_member_detail(profile_row public.profiles, detail_name text)
returns text
language sql immutable
set search_path = ''
as $$
  select case detail_name
    when 'handle' then profile_row.handle
    when 'pen_name' then profile_row.pen_name
    when 'bio' then profile_row.bio
    when 'country' then profile_row.country_code
      || case when profile_row.legal_region_code = '' then '' else '-' || profile_row.legal_region_code end
    when 'locale' then profile_row.locale
    when 'avatar' then case when profile_row.avatar_picture_id is not null then 'picture'
                            when profile_row.avatar_recipe is not null then 'drawn' end
  end;
$$;

/**
 * member_country_problem: the checks a country staff pick for a member must pass (ADMIN-EDIT).
 * What changed (REGION-1): the value may name a region ("CA-QC"), which must have a rule of its own
 * and whose ages then count; the age is the exact one from the date of birth (DOB-1), so the
 * birthday itself decides.
 * Inputs: the account and the value. Returns null, 'unknown_country' or 'under_country_age'.
 */
create or replace function public.member_country_problem(target_user_id uuid, candidate text)
returns text
language plpgsql stable security definer
set search_path = ''
as $$
declare
  typed_region text := split_part(candidate, '-', 2);
  place jsonb := public.sign_up_country(
    jsonb_build_object('country', split_part(candidate, '-', 1), 'legal_region', typed_region));
  profile_row public.profiles;
begin
  -- Step 1: a real country code, and a region only when it has a rule of its own.
  if place ->> 'country' is null or candidate !~ '^[A-Z]{2}(-[A-Z0-9]{1,3})?$'
    or place ->> 'region' is distinct from typed_region then
    return 'unknown_country';
  end if;
  -- Step 2: the age rule of that place for this member (S1-E2-10).
  select * into profile_row from public.profiles where profiles.id = target_user_id;
  if public.age_rule_outcome_for_age(
       public.person_age(profile_row.birth_date, profile_row.birth_year, profile_row.birth_month,
         (now() at time zone 'Europe/Bucharest')::date),
       place ->> 'country', place ->> 'region') in ('blocked', 'under_minimum') then
    return 'under_country_age';
  end if;
  return null;
end;
$$;

/**
 * write_member_detail: saves one checked account detail on a member's profile (ADMIN-EDIT).
 * What changed (REGION-1): the country saves the region after its dash, or none.
 * Inputs: the account, the detail and its checked value. Returns nothing. Raises nothing.
 */
create or replace function public.write_member_detail(target_user_id uuid, detail_name text, new_value text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  needed_before boolean;
begin
  if detail_name = 'handle' then
    update public.profiles set handle = new_value, handle_changed_at = null where profiles.id = target_user_id;
  elsif detail_name = 'pen_name' then
    update public.profiles set pen_name = new_value, pen_name_changed_at = null where profiles.id = target_user_id;
  elsif detail_name = 'bio' then
    update public.profiles set bio = new_value where profiles.id = target_user_id;
  elsif detail_name = 'locale' then
    update public.profiles set locale = new_value where profiles.id = target_user_id;
  elsif detail_name = 'avatar' then
    update public.profiles set avatar_picture_id = null, avatar_recipe = null where profiles.id = target_user_id;
  elsif detail_name = 'country' then
    -- A consent the old place didn't ask for starts the 14 days' grace (S1-E2-10, as set_my_country()).
    needed_before := coalesce(public.needs_country_consent(target_user_id), false);
    update public.profiles set country_code = split_part(new_value, '-', 1),
      legal_region_code = split_part(new_value, '-', 2), country_chosen_at = now()
      where profiles.id = target_user_id;
    if public.needs_country_consent(target_user_id) and not needed_before then
      update public.profiles set consent_grace_until = now() + interval '14 days' where profiles.id = target_user_id;
    end if;
  end if;
end;
$$;

-- A new column in the answer needs the function made again.
drop function public.admin_member_details(uuid);

/**
 * admin_member_details: the account details staff may see and change (ADMIN-EDIT).
 * What changed (REGION-1): legal_region_code, the province or state with its own age rule ('' for
 * none, 'ZZ' for not known), so staff can see and correct it.
 * Inputs: the account. Returns one row, never the date or year of birth.
 * Errors: insufficient_privilege without the Users area; check_violation for no such account.
 */
create function public.admin_member_details(target_user_id uuid)
returns table (handle text, pen_name text, bio text, country_code text, legal_region_code text,
  locale text, has_own_avatar boolean)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Step 1: owner, admin, moderator and support, in a staff session.
  if not public.staff_may('users', 'view') then
    raise exception 'Only staff with the Users area can read account details.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: the live account's details.
  return query
    select profiles.handle, profiles.pen_name, profiles.bio, profiles.country_code,
           profiles.legal_region_code, profiles.locale,
           (profiles.avatar_picture_id is not null or profiles.avatar_recipe is not null)
    from public.profiles
    where profiles.id = target_user_id and profiles.deleted_at is null;
  if not found then
    raise exception 'There is no such account.' using errcode = 'check_violation', hint = 'no_such_account';
  end if;
end;
$$;

comment on function public.admin_member_details(uuid) is
  'The account details staff may see and change, never the year of birth (ADMIN-EDIT; the region since REGION-1).';
revoke all on function public.admin_member_details(uuid) from public, anon;
grant execute on function public.admin_member_details(uuid) to authenticated;
