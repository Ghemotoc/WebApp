-- DOB-1 (part a, the database): a full date of birth for every member.
--
-- Robert, 9 Dec 2026 (project chat): no funding for an age check everywhere, so every member gives
-- their full date of birth and is responsible for it (a false date closes the account); Didit
-- checks ages only in the UK, Australia and Brazil, and sign-up from those three countries stays
-- closed until Didit is live (Robert, 10 Dec 2026, LEGAL decision cards). Members who joined with
-- a year of birth give the full date at their next sign-in, on the Finish account page (board H17).
-- Build brief: "Date of birth build brief (bundle DOB-1)" in the doc "Legal: Terms, Community
-- guidelines and date of birth, version 1.0". This replaces CLAUDE.md rule 5's "no full dates of
-- birth" (changed in the same pull request).
--
-- What this adds:
-- 1. profiles.birth_date, kept in step with birth_year and birth_month by a trigger, so every rule
--    that still reads the year and month keeps working (they read it to the month, which is only
--    ever more careful: someone whose birthday was earlier this month counts as a year younger).
-- 2. Exact ages: age_on(), age_band_for_age(), person_age(), person_age_band(); age_band(),
--    age_band_of(), account_state() and needs_country_consent() use the exact date when there is
--    one. The country rules and sign-up outcomes take an age (…_for_age) and the old year-and-month
--    versions hand theirs over, so both answer the same.
-- 3. Sign-up takes a date of birth ('birth_date' in the sign-up data). While the date_of_birth_rules
--    flag is off it still takes a year, so the live site and older tests keep working.
-- 4. The date_of_birth_rules flag (off until the new look's switch-over, with Terms and Privacy 1.0):
--    sign-up needs the date; an account without one is 'birth_date_missing' (reads, can't write)
--    until set_my_birth_date(); and sign-up from a country in the age_check_countries setting
--    (GB, AU, BR) is closed until the didit_live flag is on.
-- 5. set_my_birth_date() for the member (once), my_finish_account() for the Finish account page,
--    and admin_set_birth_date() for staff, with a reason, the audit log and a notice to the member.
-- No new table and no new policy: the column sits on profiles, which only its owner reads
-- (profiles_select_own) and nobody updates directly (no update grant).
-- Who calls it: src/features/auth (sign-up, Finish account) and src/features/staff (DOB-1b).

/* ---------- 1. The column and its trigger ---------- */

-- The account_status value 'birth_date_missing' comes from 20270205101016_dob1_a_enums.

alter table public.profiles add column birth_date date;

alter table public.profiles
  add constraint profiles_birth_date_is_plausible check (birth_date >= date '1900-01-01');

comment on column public.profiles.birth_date is
  'The full date of birth (DOB-1; Robert, 9 Dec 2026). Null only for members who joined with a year and haven''t given the date yet. Read only by the member (profiles_select_own); staff change it through admin_set_birth_date().';

/**
 * keep_birth_year_with_birth_date(): trigger on profiles, before a date of birth is saved.
 * Refuses a day in the future, keeps the year (and month) given at sign-up fixed, and copies the
 * date's year and month into birth_year and birth_month, which the older age rules still read
 * (DOB-1). Returns the row to save; raises check_violation (hint not_a_past_day or
 * birth_year_fixed).
 */
create or replace function public.keep_birth_year_with_birth_date()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.birth_date is null then
    return new;
  end if;
  -- Step 1: a day that hasn't come yet can't be a date of birth (Romanian time, like every age rule).
  if new.birth_date > (now() at time zone 'Europe/Bucharest')::date then
    raise exception 'A date of birth must be a day in the past.'
      using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  -- Step 2: the year of birth set at sign-up never changes, for anyone (S1-E2-12; Robert,
  -- 25 Oct 2026), and nor does a month given with it, so the full date must agree with them.
  -- profiles_birth_year_never_changes only fires when a statement names birth_year, so the
  -- check is repeated here for a statement that names only birth_date.
  if tg_op = 'UPDATE' and old.birth_year is not null and (
       extract(year from new.birth_date)::smallint <> old.birth_year
       or (old.birth_month is not null and extract(month from new.birth_date)::smallint <> old.birth_month)) then
    raise exception 'The date of birth must match the year of birth given at sign-up.'
      using errcode = 'check_violation', hint = 'birth_year_fixed';
  end if;
  -- Step 3: the year and month follow the date.
  new.birth_year := extract(year from new.birth_date)::smallint;
  new.birth_month := extract(month from new.birth_date)::smallint;
  return new;
end;
$$;

comment on function public.keep_birth_year_with_birth_date() is
  'Trigger: refuses a future date of birth or one that disagrees with the year (and month) given at sign-up, and keeps birth_year and birth_month in step with birth_date (DOB-1).';

revoke execute on function public.keep_birth_year_with_birth_date() from public, anon, authenticated;

create trigger profiles_birth_date_sets_year
  before insert or update of birth_date on public.profiles
  for each row execute function public.keep_birth_year_with_birth_date();

/* ---------- 2. Exact ages ---------- */

/**
 * age_on(): a person's age in whole years on a day.
 * birth_date - the date of birth; on_date - the day. Returns null without a date of birth.
 * 29 February birthdays count on 1 March in other years (Postgres age()).
 */
create or replace function public.age_on(birth_date date, on_date date)
returns integer
language sql
immutable
set search_path = ''
as $$
  select extract(year from age(on_date, birth_date))::integer;
$$;

comment on function public.age_on(date, date) is
  'A person''s age in whole years on a day, from the full date of birth (DOB-1).';

/**
 * age_band_for_age(): the age group for an age, with the age check's "13 or over" keeping under-18
 * protections on whatever the age says (as age_band_from_birth() does).
 * age - whole years, or null; check_result - the age check's result. Returns the group.
 */
create or replace function public.age_band_for_age(age integer, check_result public.age_check_result)
returns public.age_band
language sql
immutable
set search_path = ''
as $$
  select case
    when age is null then 'unknown'::public.age_band
    when age < 13 then 'under_13'
    when age < 16 then '13_to_15'
    when age < 18 then '16_to_17'
    -- A "13 or over" check result keeps under-18 protections on (S1-E2-02).
    when check_result = '13_or_over' then '16_to_17'
    else '18_plus'
  end;
$$;

comment on function public.age_band_for_age(integer, public.age_check_result) is
  'The age group for an age in whole years; 13_or_over caps below 18 (DOB-1, as age_band_from_birth).';

/**
 * person_age(): a person's age on a day: exact from the date of birth, else the youngest the year
 * (and month) allow. Returns null when nothing is known.
 */
create or replace function public.person_age(birth_date date, birth_year integer, birth_month integer, on_date date)
returns integer
language sql
immutable
set search_path = ''
as $$
  select case
    when birth_date is not null then public.age_on(birth_date, on_date)
    else public.youngest_age(birth_year, birth_month, on_date)
  end;
$$;

comment on function public.person_age(date, integer, integer, date) is
  'A person''s age on a day: exact from birth_date, else the youngest the year and month allow (DOB-1).';

/**
 * person_age_band(): a person's age group on a day, exact from the date of birth when there is one,
 * else from the year and month as before (DOB-1). Returns 'unknown' when nothing is known.
 */
create or replace function public.person_age_band(
  birth_date date, birth_year integer, birth_month integer, check_result public.age_check_result, on_date date)
returns public.age_band
language sql
immutable
set search_path = ''
as $$
  select case
    when birth_date is not null then public.age_band_for_age(public.age_on(birth_date, on_date), check_result)
    else public.age_band_from_birth(birth_year, birth_month, check_result, on_date)
  end;
$$;

comment on function public.person_age_band(date, integer, integer, public.age_check_result, date) is
  'A person''s age group on a day: exact from birth_date, else from the year and month (DOB-1).';

revoke execute on function public.person_age(date, integer, integer, date) from public, anon, authenticated;
revoke execute on function public.person_age_band(date, integer, integer, public.age_check_result, date)
  from public, anon, authenticated;

/**
 * age_band(): the signed-in user's age group, now exact from the date of birth when there is one.
 */
create or replace function public.age_band()
returns public.age_band
language sql
stable
security definer
set search_path = ''
as $$
  select case
    -- Step 1: a staff account (a staff role or the staff domain) reads as an adult.
    when (select auth.uid()) is not null and public.is_staff_account((select auth.uid()))
      then '18_plus'::public.age_band
    -- Step 2: anyone else: the group from the date (or year) of birth and the age check, unknown if
    -- signed out (DOB-1: exact from the date of birth).
    else coalesce(
      (
        select public.person_age_band(
          profiles.birth_date,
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
$$;

/**
 * age_band_of(): one person's age group today, exact from the date of birth when there is one.
 */
create or replace function public.age_band_of(person_id uuid)
returns public.age_band
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select public.person_age_band(profiles.birth_date, profiles.birth_year, profiles.birth_month,
       profiles.age_check_result, (now() at time zone 'Europe/Bucharest')::date)
     from public.profiles where profiles.id = person_id),
    'unknown');
$$;

/* ---------- 3. The country rules and sign-up outcomes, by age ---------- */

/**
 * age_rule_outcome_for_age(): what a country's age rule says about someone this old:
 * blocked, under_minimum, consent_needed, ok, or unknown without an age (MARKETS-1, DOB-1).
 */
create or replace function public.age_rule_outcome_for_age(age integer, country_code text, region_code text default '')
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  rule public.country_age_rules := public.age_rule_for(country_code, region_code);
begin
  if age is null then
    return 'unknown';
  end if;
  if rule.signup_blocked_below is not null and age < rule.signup_blocked_below then
    return 'blocked';
  end if;
  if age < rule.minimum_age then
    return 'under_minimum';
  end if;
  if age < rule.parental_consent_below then
    return 'consent_needed';
  end if;
  return 'ok';
end;
$$;

comment on function public.age_rule_outcome_for_age(integer, text, text) is
  'What a country''s age rule says about an age: blocked, under_minimum, consent_needed, ok or unknown (MARKETS-1, DOB-1).';

-- Readable by everyone, like age_rule_outcome(): the sign-up form asks it before an account exists.
revoke execute on function public.age_rule_outcome_for_age(integer, text, text) from public;
grant execute on function public.age_rule_outcome_for_age(integer, text, text) to anon, authenticated;

/**
 * age_rule_outcome(): the same, from a year (and month) of birth: the youngest age they allow.
 */
create or replace function public.age_rule_outcome(birth_year integer, birth_month integer, country_code text, region_code text default '')
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.age_rule_outcome_for_age(
    public.youngest_age(birth_year, birth_month, (now() at time zone 'Europe/Bucharest')::date),
    country_code, region_code);
$$;

/**
 * needs_country_consent(): whether a member still needs a parent's or guardian's yes under their
 * country's rule, now from the exact date of birth when there is one (DOB-1).
 */
create or replace function public.needs_country_consent(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_feature_enabled('parental_consent')
    and public.age_rule_outcome_for_age(
          public.person_age(profiles.birth_date, profiles.birth_year, profiles.birth_month,
            (now() at time zone 'Europe/Bucharest')::date),
          profiles.country_code, profiles.legal_region_code) = 'consent_needed'
    and not public.has_parental_consent(target_user_id)
  from public.profiles where profiles.id = target_user_id;
$$;

/**
 * sign_up_age_outcome_for_age(): the product's own age rules for someone this old at sign-up:
 * under_13, adults_only (while that flag is on and they are under 18) or ok (S1-E2-02, DOB-1).
 */
create or replace function public.sign_up_age_outcome_for_age(age integer)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when age is null then 'date_needed'
    when public.age_band_for_age(age, 'pending') = 'under_13' then 'under_13'
    when public.is_feature_enabled('adults_only') and age < 18 then 'adults_only'
    else 'ok'
  end;
$$;

comment on function public.sign_up_age_outcome_for_age(integer) is
  'The product''s own age rules at sign-up for an age: under_13, adults_only, date_needed or ok (S1-E2-02, DOB-1).';

revoke execute on function public.sign_up_age_outcome_for_age(integer) from public;
grant execute on function public.sign_up_age_outcome_for_age(integer) to anon, authenticated;

/**
 * sign_up_market_outcome_for_age(): whether someone this old may join from this country:
 * ok or under_market_age, from the country's age rule (S1-E2-10, MARKETS-1, DOB-1).
 */
create or replace function public.sign_up_market_outcome_for_age(country_code text, age integer, region_code text default '')
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: the invited test admits adults from anywhere (Q6b, Q6c), as before.
  if public.is_feature_enabled('invite_only') and public.is_feature_enabled('adults_only') then
    return 'ok';
  end if;
  -- Step 2: every country is open (Robert, 30 Nov 2026); only the country's own ages can refuse.
  -- An unknown country gets the default rule ('ZZ') through age_rule_for().
  if public.age_rule_outcome_for_age(age, country_code, coalesce(region_code, ''))
     in ('blocked', 'under_minimum') then
    return 'under_market_age';
  end if;
  return 'ok';
end;
$$;

comment on function public.sign_up_market_outcome_for_age(text, integer, text) is
  'Whether someone this old may join from this country: ok or under_market_age (S1-E2-10, MARKETS-1, DOB-1).';

revoke execute on function public.sign_up_market_outcome_for_age(text, integer, text) from public;
grant execute on function public.sign_up_market_outcome_for_age(text, integer, text) to anon, authenticated;

/**
 * sign_up_market_outcome(): the same, from a year (and month) of birth.
 */
create or replace function public.sign_up_market_outcome(country_code text, birth_year integer, birth_month integer default null, region_code text default '')
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.sign_up_market_outcome_for_age(country_code,
    public.youngest_age(birth_year, birth_month, (now() at time zone 'Europe/Bucharest')::date), region_code);
$$;

/**
 * closed_market_age_outcome_for_age(): the country's ages for a person an invite lets in from a
 * closed market: under_market_age or ok (INVITE-MARKET, DOB-1).
 */
create or replace function public.closed_market_age_outcome_for_age(country_code text, age integer, region_code text default '')
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when public.age_rule_outcome_for_age(age, country_code, coalesce(region_code, ''))
      in ('blocked', 'under_minimum') then 'under_market_age'
    else 'ok'
  end;
$$;

comment on function public.closed_market_age_outcome_for_age(text, integer, text) is
  'Internal: the country''s ages still apply to a person an invite lets in from a closed market (INVITE-MARKET, DOB-1).';

revoke execute on function public.closed_market_age_outcome_for_age(text, integer, text) from public, anon, authenticated;

/**
 * sign_up_birth_date(): the date of birth from the sign-up data, checked: a real day, from 1900,
 * not in the future. Raises check_violation "Sign-up refused by the age rules: date_needed."
 */
create or replace function public.sign_up_birth_date(sign_up_data jsonb)
returns date
language plpgsql
stable
set search_path = ''
as $_$
declare
  date_text text := sign_up_data ->> 'birth_date';
  typed_date date;
begin
  -- Step 1: the shape the form sends, YYYY-MM-DD.
  if date_text is null or date_text !~ '^\d{4}-\d{2}-\d{2}$' then
    raise exception 'Sign-up refused by the age rules: date_needed.' using errcode = 'check_violation';
  end if;
  -- Step 2: a real day (no 31 February).
  begin
    typed_date := date_text::date;
  exception when others then
    raise exception 'Sign-up refused by the age rules: date_needed.' using errcode = 'check_violation';
  end;
  -- Step 3: a day from 1900 on and not in the future.
  if typed_date < date '1900-01-01' or typed_date > (now() at time zone 'Europe/Bucharest')::date then
    raise exception 'Sign-up refused by the age rules: date_needed.' using errcode = 'check_violation';
  end if;
  return typed_date;
end;
$_$;

comment on function public.sign_up_birth_date(jsonb) is
  'Internal: the date of birth from the sign-up data, checked: a real past day from 1900 (DOB-1).';

revoke execute on function public.sign_up_birth_date(jsonb) from public, anon, authenticated;

/**
 * is_age_check_country_closed(): whether sign-up from this country waits for the age check:
 * the country is in the age_check_countries setting (GB, AU, BR), the date-of-birth rules are on
 * and Didit isn't live yet (Robert, 10 Dec 2026).
 */
create or replace function public.is_age_check_country_closed(country_code text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_feature_enabled('date_of_birth_rules')
    and not public.is_feature_enabled('didit_live')
    and coalesce(public.setting_value('age_check_countries'), '[]'::jsonb) ? upper(coalesce(country_code, ''));
$$;

comment on function public.is_age_check_country_closed(text) is
  'Whether sign-up from this country is closed until the age check (Didit) is live: GB, AU and BR (DOB-1; Robert, 10 Dec 2026).';

-- Readable by everyone: the join page shows the closed-country page (board H16b) before sign-up.
revoke execute on function public.is_age_check_country_closed(text) from public;
grant execute on function public.is_age_check_country_closed(text) to anon, authenticated;

/**
 * sign_up_rule_of(): names the rule behind a sign-up refusal; DOB-1 adds age_check_country for
 * a country whose sign-up waits for the age check (board H16b).
 */
create or replace function public.sign_up_rule_of(message text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when message like '%age_check_country_closed%' then 'age_check_country'
    when message like '%age rules%' then 'age'
    when message like '%market rules%' then 'market'
    when message like '%username%' or message like '%profiles_handle%' then 'username'
    when message like '%invit%' then 'invite'
    when message like '%staff rules%' then 'staff'
    else 'terms'
  end;
$$;

comment on function public.sign_up_rule_of(text) is
  'Internal: names the rule behind a sign-up refusal; age_check_country for GB, AU and BR until Didit (S1-E2-09, DOB-1).';

/* ---------- 4. Sign-up with a date of birth ---------- */

/**
 * sign_up_age(): the new member's age today from the sign-up data, with the date of birth (or, while
 * the date-of-birth rules are off, the year and month) it came from. Raises the age rules' refusals.
 */
create or replace function public.sign_up_age(sign_up_data jsonb)
returns table (age integer, birth_date date, birth_year smallint, birth_month smallint)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  today date := (now() at time zone 'Europe/Bucharest')::date;
begin
  -- Step 1: the date of birth, the form's answer since DOB-1.
  if sign_up_data ? 'birth_date' then
    birth_date := public.sign_up_birth_date(sign_up_data);
    birth_year := extract(year from birth_date)::smallint;
    birth_month := extract(month from birth_date)::smallint;
    age := public.age_on(birth_date, today);
  -- Step 2: once the date-of-birth rules are on, nothing else will do.
  elsif public.is_feature_enabled('date_of_birth_rules') then
    raise exception 'Sign-up refused by the age rules: date_needed.' using errcode = 'check_violation';
  -- Step 3: until then a year (and month) still works, with the year's own question (S1-E2-02).
  else
    birth_year := public.sign_up_birth_year(sign_up_data);
    birth_month := public.sign_up_birth_month(sign_up_data, birth_year);
    if public.sign_up_age_outcome(birth_year, birth_month) <> 'ok' then
      raise exception 'Sign-up refused by the age rules: %.', public.sign_up_age_outcome(birth_year, birth_month)
        using errcode = 'check_violation';
    end if;
    age := public.youngest_age(birth_year, birth_month, today);
  end if;
  -- Step 4: the product's own age rules for that age.
  if public.sign_up_age_outcome_for_age(age) <> 'ok' then
    raise exception 'Sign-up refused by the age rules: %.', public.sign_up_age_outcome_for_age(age)
      using errcode = 'check_violation';
  end if;
  return next;
end;
$$;

comment on function public.sign_up_age(jsonb) is
  'Internal: the new member''s age from the date of birth (or, while date_of_birth_rules is off, the year), after the age rules (S1-E2-02, DOB-1).';

revoke execute on function public.sign_up_age(jsonb) from public, anon, authenticated;

/**
 * create_profile_from_sign_up(): the sign-up rules and the new profile, now with the date of birth
 * (DOB-1) and the age-check countries closed while Didit isn't live.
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
  birth record;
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

  -- Step 1: the date of birth (DOB-1; the year and month while its rules are off) and the
  -- product's own age rules (S1-E2-02).
  select * into birth from public.sign_up_age(sign_up_data);

  -- Step 2: the country: the person's own answer, else the connection's (S1-E2-10), and its rules.
  -- DOB-1 (Robert, 10 Dec 2026): sign-up from the UK, Australia and Brazil waits for the age check.
  -- INVITE-MARKET (Robert, 26 Nov 2026): a working invite lets the person in from a country that
  -- isn't open yet; the country's own age rule still applies. Otherwise (MARKETS-2b) a closed or
  -- unknown market waits on the list while it is on.
  country := coalesce(place ->> 'country', public.verified_signup_country(sign_up_data ->> 'signup_context'));
  if public.is_age_check_country_closed(country) then
    raise exception 'Sign-up refused by the market rules: age_check_country_closed.'
      using errcode = 'check_violation';
  end if;
  outcome := public.sign_up_market_outcome_for_age(country, birth.age, place ->> 'region');
  if outcome = 'market_closed' and public.invite_opens_closed_market(sign_up_data ->> 'invite_code') then
    invite_skips_market := true;
    outcome := public.closed_market_age_outcome_for_age(country, birth.age, place ->> 'region');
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
  'Internal: the sign-up rules and the new profile and consents, then the scrambled IP and the returning-user check (S1-E2-01, 02, 04, 10, S1-E11-17; shared since S1-E2-09; ADMIN-2 part f2; class codes IDEAS-3c; an invite lets in from a closed market, INVITE-MARKET; open sign-up and Pro, OPEN-SIGNUP; date of birth and the age-check countries, DOB-1).';

/* ---------- 5. The account gate ---------- */

/**
 * account_state(): why an account can or cannot write. DOB-1 adds birth_date_missing (while the
 * date-of-birth rules are on) and reads the age from the exact date when there is one.
 */
create or replace function public.account_state(target_user_id uuid)
returns public.account_status
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  profile_row public.profiles;
  email_confirmed_on timestamptz;
  band public.age_band;
  adults_only boolean := public.is_feature_enabled('adults_only');
  today date := (now() at time zone 'Europe/Bucharest')::date;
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

  -- Step 4c: no date of birth yet. Once the date-of-birth rules are on, a member who joined with a
  -- year gives the full date on the Finish account page before writing again; reading stays open
  -- (DOB-1; Robert, 9 Dec 2026).
  if public.is_feature_enabled('date_of_birth_rules') and profile_row.birth_date is null then
    return 'birth_date_missing';
  end if;

  -- Step 5: the age rules (S1-E2-02, S1-E2-08), the age check before a parent is asked. The age is
  -- exact from the date of birth when there is one (DOB-1), and a date below the country's own
  -- minimum age follows the same path as a sign-up would.
  if profile_row.age_check_result = 'failed' then
    return 'age_check_failed';
  end if;
  band := public.person_age_band(
    profile_row.birth_date,
    profile_row.birth_year,
    profile_row.birth_month,
    profile_row.age_check_result,
    today
  );
  if band = 'under_13' or (adults_only and band <> '18_plus') then
    return 'minor_not_admitted';
  end if;
  if profile_row.birth_date is not null
     and public.age_rule_outcome_for_age(public.age_on(profile_row.birth_date, today),
           profile_row.country_code, profile_row.legal_region_code) in ('blocked', 'under_minimum') then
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
$$;

/* ---------- 6. The member's own date, the Finish account page and the staff correction ---------- */

/**
 * birth_date_problem(): why a typed date of birth can't be saved, or null when it can:
 * not_a_past_day for a missing, future or pre-1900 day (DOB-1).
 */
create or replace function public.birth_date_problem(typed_date date)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when typed_date is null
      or typed_date < date '1900-01-01'
      or typed_date > (now() at time zone 'Europe/Bucharest')::date then 'not_a_past_day'
  end;
$$;

comment on function public.birth_date_problem(date) is
  'Internal: not_a_past_day when a date of birth is missing, in the future or before 1900; else null (DOB-1).';

revoke execute on function public.birth_date_problem(date) from public, anon, authenticated;

/**
 * set_my_birth_date(): the member gives their date of birth, once, on the Finish account page
 * (board H17). Later changes go through staff (admin_set_birth_date). A date below the age rules
 * leaves the account read-only, as a sign-up would be refused.
 * new_birth_date - the day. Returns the account's state after the save (account_status as text).
 * Raises insufficient_privilege when signed out or for a staff account, check_violation with hint
 * already_set, not_a_past_day or birth_year_fixed (a date in another year than the one given at
 * sign-up: only the age check can change the year).
 */
create or replace function public.set_my_birth_date(new_birth_date date)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  profile_row public.profiles;
begin
  -- Step 1: a signed-in member's live profile (staff accounts have no date of birth).
  if caller_id is null then
    raise exception 'Log in first.' using errcode = 'insufficient_privilege';
  end if;
  if public.is_staff_account(caller_id) then
    raise exception 'A staff account has no date of birth.' using errcode = 'insufficient_privilege';
  end if;
  select * into profile_row from public.profiles
  where profiles.id = caller_id and profiles.deleted_at is null
  for update;
  if not found then
    raise exception 'Log in first.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only once; a mistake afterwards goes to staff.
  if profile_row.birth_date is not null then
    raise exception 'The date of birth is already saved. Staff can correct it.'
      using errcode = 'check_violation', hint = 'already_set';
  end if;
  -- Step 3: a real past day.
  if public.birth_date_problem(new_birth_date) is not null then
    raise exception 'A date of birth must be a day in the past.'
      using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  -- Step 4: save it (the trigger brings the year and month along) and say where the account stands.
  update public.profiles set birth_date = new_birth_date where profiles.id = caller_id;
  return public.account_state(caller_id)::text;
end;
$$;

comment on function public.set_my_birth_date(date) is
  'The member gives their date of birth once, on the Finish account page; answers the account''s state (DOB-1, board H17).';

revoke execute on function public.set_my_birth_date(date) from public, anon;
grant execute on function public.set_my_birth_date(date) to authenticated;

/**
 * my_finish_account(): what the Finish account page (board H17) still asks of the signed-in member:
 * {needs_birth_date, needs_email, email, email_sent_at}. Nothing is asked of a staff account.
 * Returns null when signed out.
 */
create or replace function public.my_finish_account()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'needs_birth_date', public.is_feature_enabled('date_of_birth_rules')
      and profiles.birth_date is null and not public.is_staff_account(profiles.id),
    'needs_email', users.email_confirmed_at is null,
    -- The member's own address, for "Link sent to {email}"; nobody else reads this.
    'email', users.email,
    'email_sent_at', users.confirmation_sent_at)
  from public.profiles
  join auth.users on users.id = profiles.id
  where profiles.id = (select auth.uid()) and profiles.deleted_at is null;
$$;

comment on function public.my_finish_account() is
  'What the Finish account page still asks of the caller: the date of birth, the email confirmation (DOB-1, board H17).';

revoke execute on function public.my_finish_account() from public, anon;
grant execute on function public.my_finish_account() to authenticated;

-- A staff correction of the date of birth is a staff change record like the other details.
alter table public.profile_staff_changes drop constraint profile_staff_changes_detail_is_known;
alter table public.profile_staff_changes
  add constraint profile_staff_changes_detail_is_known
    check (detail = any (array['handle', 'pen_name', 'bio', 'avatar', 'country', 'locale', 'birth_date']));

/**
 * admin_set_birth_date(): staff correct a member's date of birth with a reason: the record, the
 * audit log and a notice to the member, in one transaction (DOB-1 build brief; ADMIN-EDIT pattern).
 * target_user_id - the member; new_birth_date - the day; reason_given - why.
 * Staff correct the day and month only: the year never changes, for anyone (S1-E2-12), and the
 * trigger refuses another year with hint birth_year_fixed (ADMIN-EDIT: only the age check moves
 * the year).
 * Returns the saved date. Raises as require_account_action_allowed() does, then check_violation
 * with hint not_a_past_day, unchanged or birth_year_fixed.
 */
create or replace function public.admin_set_birth_date(target_user_id uuid, new_birth_date date, reason_given text)
returns date
language plpgsql
security definer
set search_path = ''
as $$
declare
  old_date date;
  change_id uuid;
begin
  -- Step 1: the shared checks: a staff role that may act on accounts, not their own, a reason,
  -- a live account.
  perform public.require_account_action_allowed(target_user_id, reason_given);
  -- Step 2: a real past day, and a real change.
  if public.birth_date_problem(new_birth_date) is not null then
    raise exception 'A date of birth must be a day in the past.'
      using errcode = 'check_violation', hint = 'not_a_past_day';
  end if;
  select profiles.birth_date into old_date from public.profiles
  where profiles.id = target_user_id for update;
  if old_date is not distinct from new_birth_date then
    raise exception 'That is already the account''s date of birth.'
      using errcode = 'check_violation', hint = 'unchanged';
  end if;
  -- Step 3: save it; the trigger brings the year and month along.
  update public.profiles set birth_date = new_birth_date where profiles.id = target_user_id;
  -- Step 4: the record, the audit row and the notice, in the same transaction. The record that
  -- other staff and the member's notice read keeps no dates (staff see the age group only,
  -- architecture 1.8.3); the dates stay in the append-only audit log, which only admins read.
  insert into public.profile_staff_changes (user_id, changed_by_user_id, detail, reason_text, before_value, after_value)
  values (target_user_id, (select auth.uid()), 'birth_date', btrim(reason_given), null, null)
  returning id into change_id;
  perform public.log_staff_action(
    'account.birth_date_changed_by_staff', 'profiles', target_user_id::text, target_user_id, btrim(reason_given),
    jsonb_build_object('birth_date', old_date), jsonb_build_object('birth_date', new_birth_date));
  insert into public.notifications (user_id, kind, profile_change_id, is_required)
  values (target_user_id, 'profile_changed_by_staff', change_id, true);
  return new_birth_date;
end;
$$;

comment on function public.admin_set_birth_date(uuid, date, text) is
  'Staff correct a member''s date of birth with a reason: recorded, logged and the member told (DOB-1).';

revoke execute on function public.admin_set_birth_date(uuid, date, text) from public, anon;
grant execute on function public.admin_set_birth_date(uuid, date, text) to authenticated;

/**
 * erase_closed_account(): empties a deleted account's profile and login, now with the date of
 * birth too (DOB-1; S1-E13-03 otherwise unchanged).
 */
create or replace function public.erase_closed_account(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the profile: deleted, with its personal details gone (the date of birth included).
  update public.profiles
  set deleted_at = coalesce(profiles.deleted_at, now()), birth_date = null, birth_year = null, birth_month = null,
      age_checked_at = null, age_check_method = null, pen_name = null, pen_name_changed_at = null,
      bio = '', headline = '', website_url = null, birthday_month = null, region_code = null, country_code = null,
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

/* ---------- 7. The switches ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('date_of_birth_rules', false, true,
   'While on, sign-up needs the full date of birth, a member without one gives it on the Finish account page before writing again, and sign-up from the age_check_countries waits for Didit (DOB-1; Robert, 9 and 10 Dec 2026). Switched on with the new look and Terms and Privacy 1.0.'),
  ('didit_live', false, true,
   'While on, the Didit age check is live (its data processing agreement signed and listed in the Privacy notice), so sign-up from the age_check_countries opens with the check after joining (DOB-1; Robert, 10 Dec 2026).')
on conflict (key) do nothing;

insert into public.settings (key, value, is_public, description) values
  ('age_check_countries', '["GB", "AU", "BR"]'::jsonb, true,
   'Countries whose law doesn''t accept a typed date of birth: sign-up there needs the Didit age check, and is closed until didit_live is on (DOB-1; Robert, 10 Dec 2026).')
on conflict (key) do nothing;
