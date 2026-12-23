-- Database tests for the safety contacts an app shows on the Report sheet (APPS-3d; S1-E10-13a).
-- What it proves:
-- - a signed-out reader gets a country's contacts, emergency first, and never the staff kinds;
-- - a member gets the contacts of their own account's country without naming it;
-- - a country with none gets the international directories, and the gap is counted;
-- - no country known gets the directories and counts nothing;
-- - rubbish is refused.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

update public.profiles set country_code = 'GB' where id = '00000000-0000-4000-8000-000000000001';
delete from public.safety_contact_gaps;

/* ---------- 1. A signed-out reader ---------- */

set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select results_eq(
  $$ select country_code, kind::text, phone_number from public.safety_contacts_for('ro') limit 1 $$,
  $$ values ('RO', 'emergency', '112') $$,
  'a visitor sees Romania''s 112 first');
select is_empty(
  $$ select 1 from public.safety_contacts_for('RO') where kind in ('police_online_child', 'regulator') $$,
  'the kinds meant for staff are left out');
select results_eq(
  $$ select country_code, link from public.safety_contacts_for() $$,
  $$ values (null::text, 'https://childhelplineinternational.org/helplines/'), (null, 'https://inhope.org') $$,
  'a visitor with no known country sees the two international directories');
select results_eq(
  $$ select distinct country_code from public.safety_contacts_for('FR') $$,
  $$ values (null::text) $$,
  'a country without contacts gets the directories');
select throws_ok($$ select public.safety_contacts_for('France') $$, '23514', null,
  'a name instead of a code is refused');

/* ---------- 2. A member ---------- */

set local role authenticated;
set local request.jwt.claims to '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}';
select results_eq(
  $$ select distinct country_code from public.safety_contacts_for() $$,
  $$ values ('GB') $$,
  'a member sees the contacts of their account''s country');
select results_eq(
  $$ select distinct country_code from public.safety_contacts_for('IE') $$,
  $$ values ('IE') $$,
  'a member can pick another country');

/* ---------- 3. Gaps ---------- */

reset role;
select results_eq(
  $$ select country_code::text, times_seen::integer from public.safety_contact_gaps $$,
  $$ values ('FR', 1) $$,
  'only the country without contacts is counted, once');
select is((select count(*)::integer from public.safety_contacts where country_code = 'ZZ'), 2,
  'the directories the answers fall back to are there');

select * from finish();
rollback;
