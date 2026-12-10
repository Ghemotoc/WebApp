-- Database tests for the full date of birth (bundle DOB-1, part a; Robert, 9 and 10 Dec 2026).
-- What it proves:
-- - exact ages: age_on() counts whole years to the day, age_band_for_age() keeps the "13 or over"
--   cap, and person_age_band() reads the date when there is one (a birthday moves the group that
--   very day), else the year and month as before;
-- - sign-up takes 'birth_date': an adult's date is stored with its year and month; a day that
--   doesn't exist or hasn't come yet, and an under-13, are refused; while the date_of_birth_rules
--   flag is off a year still works, and once it is on the year alone is refused;
-- - the UK, Australia and Brazil: sign-up from there is closed while the rules are on and Didit
--   isn't live, and opens once didit_live is on; the refusal is named age_check_country;
-- - the account gate: with the rules on, a member without a date reads but can't write
--   (birth_date_missing) until set_my_birth_date(), which works once, only with the year given at
--   sign-up, and only for a signed-in member (allowed and denied); my_finish_account() says what
--   is still asked;
-- - admin_set_birth_date(): a moderator corrects the day with a reason, the audit log keeps the
--   dates, the change record and the member's notice keep none; another year, a member and a
--   missing reason are refused (allowed and denied);
-- - a future date is refused by the trigger, and erasing a closed account empties the date;
-- - the two flags start off and the age_check_countries setting holds GB, AU and BR.
-- Personas: …01 adult_writer, …07 teacher, …10 moderator.
begin;

create extension if not exists pgtap with schema extensions;

select plan(37);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;

-- Sign-up data with the current legal versions and the working seed invite; the date (or year)
-- and the country are added by each test.
create function pg_temp.sign_up_data(extra jsonb)
returns jsonb
language sql
as $$
  select jsonb_build_object(
    'invite_code', 'PERSONAS-TEST-INVITE',
    'accepted_terms_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'terms' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1),
    'accepted_privacy_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'privacy' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1)
  ) || extra;
$$;

create function pg_temp.sign_up(email text, sign_up_data jsonb)
returns uuid
language sql
as $$
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    email, 'not-a-real-hash', '{"provider": "email", "providers": ["email"]}', sign_up_data,
    now(), now(), '', '', '', ''
  )
  returning id;
$$;

-- A date of birth this many years ago today (Romanian time), so the test never ages.
create function pg_temp.born_years_ago(years integer)
returns text
language sql
as $$ select (((now() at time zone 'Europe/Bucharest')::date) - make_interval(years => years))::date::text; $$;

-- adult_writer's own year and month, as given at sign-up. They are read once here, as the
-- test owner, and written into the helper as fixed numbers: later steps call it while signed
-- in as staff, who can't read the writer's profile row, so a helper that read the table then
-- would answer null.
do $do$
declare
  writer_year integer;
  writer_month integer;
begin
  select profiles.birth_year, coalesce(profiles.birth_month, 1)
    into writer_year, writer_month
    from public.profiles where profiles.id = '00000000-0000-4000-8000-000000000001';
  execute format(
    'create function pg_temp.writer_day(day integer, year_shift integer default 0) '
    'returns date language sql immutable as %L',
    format('select make_date(%s + year_shift, %s, day)', writer_year, writer_month)
  );
end
$do$;

/* ---------- Exact ages ---------- */

select is(public.age_on('2000-03-01', '2027-02-28'), 26, 'the day before a birthday the age is still the old one');
select is(public.age_on('2000-03-01', '2027-03-01'), 27, 'on the birthday the age goes up');
select is(public.age_band_for_age(20, '13_or_over')::text, '16_to_17',
  'a "13 or over" check result keeps under-18 protections on, whatever the date says');
select is(public.age_band_for_age(20, '18_or_over')::text, '18_plus', 'a 20-year-old is an adult');
select is(public.person_age_band('2010-06-20', 2010, 6, 'pending', '2026-06-19')::text, '13_to_15',
  'the day before turning 16 the date of birth still reads 13 to 15');
select is(public.person_age_band('2010-06-20', 2010, 6, 'pending', '2026-06-20')::text, '16_to_17',
  'on the 16th birthday the date of birth reads 16 to 17');
select is(public.person_age_band(null, 2010, null, 'pending', '2026-12-31')::text, '13_to_15',
  'without a date the year still gives the youngest possible age, as before');

/* ---------- Sign-up with a date of birth ---------- */

select lives_ok(
  $$ select pg_temp.sign_up('dob.adult@example.com',
       pg_temp.sign_up_data(jsonb_build_object('birth_date', pg_temp.born_years_ago(30), 'country', 'SE'))) $$,
  'an adult signs up with a date of birth'
);
select results_eq(
  $$ select profiles.birth_date, profiles.birth_year::integer, profiles.birth_month::integer
     from public.profiles join auth.users on users.id = profiles.id where users.email = 'dob.adult@example.com' $$,
  $$ select pg_temp.born_years_ago(30)::date,
            extract(year from pg_temp.born_years_ago(30)::date)::integer,
            extract(month from pg_temp.born_years_ago(30)::date)::integer $$,
  'the date is stored, with its year and month for the older rules'
);
select throws_ok(
  $$ select pg_temp.sign_up('dob.feb31@example.com',
       pg_temp.sign_up_data('{"birth_date": "1990-02-31", "country": "SE"}')) $$,
  '23514', 'Sign-up refused by the age rules: date_needed.',
  'a day that doesn''t exist is refused'
);
select throws_ok(
  $$ select pg_temp.sign_up('dob.future@example.com',
       pg_temp.sign_up_data(jsonb_build_object('birth_date', pg_temp.born_years_ago(-1), 'country', 'SE'))) $$,
  '23514', 'Sign-up refused by the age rules: date_needed.',
  'a day that hasn''t come yet is refused'
);
select throws_ok(
  $$ select pg_temp.sign_up('dob.child@example.com',
       pg_temp.sign_up_data(jsonb_build_object('birth_date', pg_temp.born_years_ago(10), 'country', 'SE'))) $$,
  '23514', 'Sign-up refused by the age rules: under_13.',
  'a 10-year-old is refused'
);
select lives_ok(
  $$ select pg_temp.sign_up('year.only@example.com',
       pg_temp.sign_up_data(jsonb_build_object(
         'birth_year', extract(year from now())::integer - 30, 'country', 'SE'))) $$,
  'while the date-of-birth rules are off, a year of birth still signs up'
);

/* ---------- The switches on: the date, and the age-check countries ---------- */

select results_eq(
  $$ select key, is_enabled from public.feature_flags
     where key in ('date_of_birth_rules', 'didit_live') order by key $$,
  $$ values ('date_of_birth_rules', false), ('didit_live', false) $$,
  'both switches start off, until the new look''s switch-over and Didit'
);
select is(public.setting_value('age_check_countries'), '["GB", "AU", "BR"]'::jsonb,
  'the age-check countries are the UK, Australia and Brazil');

update public.feature_flags set is_enabled = true where key = 'date_of_birth_rules';

select throws_ok(
  $$ select pg_temp.sign_up('year.later@example.com',
       pg_temp.sign_up_data(jsonb_build_object(
         'birth_year', extract(year from now())::integer - 30, 'country', 'SE'))) $$,
  '23514', 'Sign-up refused by the age rules: date_needed.',
  'with the rules on, a year alone is refused'
);
select throws_ok(
  $$ select pg_temp.sign_up('dob.uk@example.com',
       pg_temp.sign_up_data(jsonb_build_object('birth_date', pg_temp.born_years_ago(30), 'country', 'GB'))) $$,
  '23514', 'Sign-up refused by the market rules: age_check_country_closed.',
  'sign-up from the UK waits for the age check'
);
select is(
  public.sign_up_rule_of('Sign-up refused by the market rules: age_check_country_closed.'),
  'age_check_country',
  'the refusal is named age_check_country, so the form can show the closed-country page'
);
select ok(public.is_age_check_country_closed('au') and not public.is_age_check_country_closed('SE'),
  'Australia is closed and Sweden is not');

update public.feature_flags set is_enabled = true where key = 'didit_live';
select lives_ok(
  $$ select pg_temp.sign_up('dob.br@example.com',
       pg_temp.sign_up_data(jsonb_build_object('birth_date', pg_temp.born_years_ago(30), 'country', 'BR'))) $$,
  'once Didit is live, sign-up from Brazil opens'
);
update public.feature_flags set is_enabled = false where key = 'didit_live';

/* ---------- The account gate and the Finish account page ---------- */

select is(public.account_state('00000000-0000-4000-8000-000000000001')::text, 'birth_date_missing',
  'with the rules on, a member who joined with a year can''t write until the date is given');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_finish_account() ->> 'needs_birth_date', 'true',
  'the Finish account page asks adult_writer for the date of birth');
select throws_ok(
  $$ select public.set_my_birth_date(pg_temp.writer_day(15, -1)) $$,
  '23514', 'The date of birth must match the year of birth given at sign-up.',
  'denied: a date in another year than the one given at sign-up'
);
select is(public.set_my_birth_date(pg_temp.writer_day(15)), 'active',
  'allowed: the member gives the date in the year given at sign-up and can write again');
select throws_ok(
  $$ select public.set_my_birth_date(pg_temp.writer_day(16)) $$,
  '23514', 'The date of birth is already saved. Staff can correct it.',
  'denied: the member gives the date once; staff correct it after'
);
select is(public.my_finish_account() ->> 'needs_birth_date', 'false', 'nothing more is asked');
select pg_temp.sign_out();

set local role anon;
select throws_ok(
  $$ select public.set_my_birth_date('1990-01-01') $$,
  '42501', null,
  'denied: a visitor can''t call set_my_birth_date'
);
reset role;

/* ---------- The staff correction ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(
  public.admin_set_birth_date('00000000-0000-4000-8000-000000000001', pg_temp.writer_day(20),
    'The member wrote to support: the day was mistyped'),
  pg_temp.writer_day(20),
  'allowed: a moderator corrects the day with a reason'
);
select throws_ok(
  $$ select public.admin_set_birth_date('00000000-0000-4000-8000-000000000001', pg_temp.writer_day(20, 1),
       'Another year') $$,
  '23514', 'The date of birth must match the year of birth given at sign-up.',
  'denied: staff can''t move the year (only the age check does)'
);
select throws_ok(
  $$ select public.admin_set_birth_date('00000000-0000-4000-8000-000000000001', pg_temp.writer_day(21), '  ') $$,
  null, null,
  'denied: a correction without a reason'
);
select pg_temp.sign_out();

select is(
  (select concat_ws('|', detail, coalesce(before_value, '-'), coalesce(after_value, '-'))
   from public.profile_staff_changes
   where user_id = '00000000-0000-4000-8000-000000000001' and detail = 'birth_date'),
  'birth_date|-|-',
  'the change record other staff read keeps no dates'
);
select ok(
  exists (select 1 from public.audit_log
          where audit_log.action = 'account.birth_date_changed_by_staff'
            and audit_log.after_values ->> 'birth_date' = pg_temp.writer_day(20)::text),
  'the audit log keeps the new date'
);
select ok(
  exists (select 1 from public.notifications
          where notifications.user_id = '00000000-0000-4000-8000-000000000001'
            and notifications.kind = 'profile_changed_by_staff' and notifications.is_required),
  'the member gets a notice they can''t switch off'
);

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(
  $$ select public.admin_set_birth_date('00000000-0000-4000-8000-000000000001', pg_temp.writer_day(22),
       'Not staff') $$,
  '42501', null,
  'denied: a member can''t correct anyone''s date of birth'
);
select pg_temp.sign_out();

/* ---------- The trigger and account deletion ---------- */

select throws_ok(
  $$ update public.profiles set birth_date = (now() at time zone 'Europe/Bucharest')::date + 1
     where id = (select id from auth.users where email = 'dob.adult@example.com') $$,
  '23514', 'A date of birth must be a day in the past.',
  'a date of birth in the future is refused'
);
create temporary table erased on commit drop as
  select id from auth.users where email = 'dob.adult@example.com';
select lives_ok(
  $$ select public.erase_closed_account((select id from erased)) $$,
  'a closed account is erased'
);
select ok(
  (select profiles.birth_date is null and profiles.birth_year is null
   from public.profiles where profiles.id = (select id from erased)),
  'erasing a closed account empties the date of birth'
);

select * from finish();

rollback;
