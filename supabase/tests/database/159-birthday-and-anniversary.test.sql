-- Database tests for the optional birthday month and the joining anniversary greeting (stories
-- S1-E2-12 and S1-E2-13; bundle PEOPLE-4; Robert, 25 Oct 2026, 07:07 to 07:11; QA-7, 6 Nov 2026:
-- the month only, never a day).
-- What it proves:
-- - the owner saves a month and clears it; a month that isn't 1 to 12 is refused;
-- - there is no birthday day anywhere, so the year of birth and the birthday can never make a
--   full date of birth (CLAUDE.md rule 5; QA-7, finding P1);
-- - the birthday never reaches a public view (get_writer_profile());
-- - the year of birth changes only through a correction by staff (S1-E2-28), not even for a database owner;
-- - staff (a moderator) correct a birthday month with a reason and it is logged; support is
--   refused;
-- - greeting_for() says birthday month all month, anniversary in the month they joined from the
--   first anniversary, and nothing otherwise.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;

/* ---------- 1. No day, anywhere ---------- */

select hasnt_column('public', 'profiles', 'birthday_day',
  'profiles has no birthday day, so it can''t make a full date of birth with birth_year');
select is_empty(
  $$ select 1 from information_schema.columns
     where table_schema = 'public' and column_name ~ '(birth|birthday)_day' $$,
  'no table in public stores a birth or birthday day');

/* ---------- 2. The owner saves it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_my_birthday(7), '{"month": 7}'::jsonb, 'the owner saves a birthday month');
select results_eq(
  $$ select birthday_month::integer from public.profiles
     where id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values (7) $$,
  'the owner reads their own birthday month back (profiles_select_own)');
select throws_ok($$ select public.set_my_birthday(13) $$, '23514', null,
  'a month that isn''t 1 to 12 is refused');
select is(public.set_my_birthday(), '{"month": null}'::jsonb, 'the owner clears it');
select lives_ok($$ select public.set_my_birthday(2) $$, 'and saves one again');

/* ---------- 3. Nobody else sees it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is_empty(
  $$ select 1 from public.profiles where id = '00000000-0000-4000-8000-000000000001' $$,
  'another member can''t read the profile row with the birthday');
select ok(
  (public.get_writer_profile('adult_writer')::text not like '%birthday%'),
  'the public profile never carries the birthday');

/* ---------- 4. Nobody changes the year directly ---------- */

select pg_temp.sign_out();
select throws_ok(
  $$ update public.profiles set birth_year = 1950 where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', null, 'not even the database owner can change a year of birth');

/* ---------- 5. Staff correct it on request ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok(
  $$ select public.admin_set_birthday('00000000-0000-4000-8000-000000000001', 'Asked by email.', 3) $$,
  '42501', null, 'denied: support can''t correct a birthday');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select ok(
  public.admin_set_birthday('00000000-0000-4000-8000-000000000001', 'Asked by email.', 3),
  'allowed: a moderator corrects a birthday month with a reason');
select pg_temp.sign_out();
select results_eq(
  $$ select before_values ->> 'birthday_month', after_values ->> 'birthday_month' from public.audit_log
     where action = 'account.birthday_corrected' and target_user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('2'::text, '3'::text) $$,
  'the correction is in the audit log with before and after');

/* ---------- 6. The greeting ---------- */

select is(public.greeting_for(5, '2024-03-01', '2026-05-20'), 'birthday_month',
  'the birthday month: birthday month all month');
select is(public.greeting_for(null, '2024-03-10', '2026-03-02'), 'anniversary',
  'the month they joined, a year or more later: anniversary');
select is(public.greeting_for(null, '2026-03-10', '2026-03-20'), null,
  'the joining month of the first year greets nothing');

select * from finish();
rollback;
