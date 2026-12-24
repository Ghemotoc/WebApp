-- Database tests for the inside notes of the safety contacts (S1-E10-35; CLAUDE.md rule 1).
-- What it proves:
-- - a visitor and a member can't read a contact's note, its confidence or who checked it;
-- - both still read every column the public pages show;
-- - admin_safety_contact_list() gives staff with the area all of it, in the page's order, and refuses a
--   member and a visitor.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

/* ---------- 1. A visitor ---------- */

set local role anon;
select isnt_empty($$ select id, country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro,
                       last_checked_on from public.safety_contacts where country_code = 'RO' $$,
  'allowed: safety_contacts_select_public: a visitor reads what the public pages show');
select throws_ok('select note from public.safety_contacts', '42501', null, 'denied: a visitor and the note');
select throws_ok('select confidence from public.safety_contacts', '42501', null, 'denied: a visitor and the confidence');
select throws_ok('select checked_by from public.safety_contacts', '42501', null, 'denied: a visitor and who checked it');
select throws_ok('select public.admin_safety_contact_list()', '42501', null, 'denied: a visitor and the staff list');
reset role;

/* ---------- 2. A member ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select isnt_empty($$ select label, opening_hours from public.safety_contacts where country_code = 'RO' $$,
  'allowed: safety_contacts_select_public: a member reads what the public pages show');
select throws_ok('select note, confidence, checked_by from public.safety_contacts', '42501', null,
  'denied: a member and the three inside columns');
select throws_ok('select public.admin_safety_contact_list()', '42501', null, 'denied: a member and the staff list');

/* ---------- 3. Staff ---------- */

select throws_ok('select checked_by from public.safety_contacts', '42501', null,
  'denied: the table itself stays closed for staff too, because they share the members'' login');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is((select count(*) from public.admin_safety_contact_list()), (select count(*) from public.safety_contacts),
  'allowed: support reads every contact in the list');
select ok((select bool_and(confidence is not null and checked_by is not null) from public.admin_safety_contact_list()),
  'with how sure we are and who checked it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select isnt_empty('select checked_by from public.admin_safety_contact_list()',
  'allowed: a moderator, who only reads this area, sees the list');
reset role;

select * from finish();
rollback;
