-- Database test: the safety contacts, checked again on 24 December 2026 (S1-E10-37).
-- What it proves: South Africa's child helpline is 116, India has numbers to call, the six contacts
-- that a person still confirms keep their old date, every other one has the new date, and running the
-- change again would find nothing left to correct.
-- Test data: the migrations' own rows. Nothing is written.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

/* ---------- 1. The corrected numbers ---------- */

select is((select phone_number from public.safety_contacts
    where country_code = 'ZA' and kind = 'child_helpline' and position = 1), '116',
  'children in South Africa see 116');
select is((select phone_number from public.safety_contacts
    where country_code = 'ZA' and kind = 'csam_hotline' and position = 1), '0800 148 148',
  'the South African hotline shows its phone number');
select is((select opening_hours from public.safety_contacts
    where country_code = 'RO' and kind = 'child_helpline' and position = 1), 'Mon to Fri 10:00 to 20:00',
  'the Romanian child helpline shows its hours and no check date');

/* ---------- 2. The missing numbers ---------- */

select results_eq(
  $$ select kind::text, phone_number from public.safety_contacts
     where country_code = 'IN' and phone_number is not null order by kind::text $$,
  $$ values ('child_helpline', '1098'), ('crisis_youth', '14416'), ('emergency', '112') $$,
  'India has an emergency number, a child helpline and a crisis line');
select is((select phone_number from public.safety_contacts
    where country_code = 'ZA' and kind = 'crisis_youth'), '0800 567 567',
  'South Africa has a crisis line');

/* ---------- 3. The check dates ---------- */

select results_eq(
  $$ select country_code, kind::text, position from public.safety_contacts
     where checked_by = 'research G4' order by country_code, kind::text, position $$,
  $$ values ('AU', 'csam_hotline', 1), ('AU', 'emergency', 1), ('AU', 'emergency', 2),
            ('AU', 'emergency', 3), ('AU', 'regulator', 1), ('US', 'emergency', 2) $$,
  'six contacts wait for a person and keep their old date');
select is((select count(*)::integer from public.safety_contacts
    where checked_by <> 'research G4' and last_checked_on < date '2026-12-24'), 0,
  'every other contact has the new check date');
select is((select count(*)::integer from public.safety_contacts
    where country_code in ('ZA', 'IN') and phone_number = '0800 55 555'), 0,
  'the number that was one digit short is gone');

select * from finish();
rollback;
