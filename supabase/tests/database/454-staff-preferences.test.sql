-- Database tests for staff pins and recent records (story S1-E11-42).
-- What it proves:
-- - staff_preferences: each policy has an allowed and a denied test: a staff member reads,
--   starts and changes only their own row; another staff member sees none of it and can't write
--   it; a member can't start a row at all;
-- - pins: at most 6, only plain staff addresses, each once;
-- - remember_staff_record(): puts a record first, moves a record opened again to the top, keeps
--   8 at most, refuses an unknown kind, and refuses a member;
-- - purge_old_staff_recent_records(): forgets records older than 30 days and keeps newer ones,
--   (run_retention_jobs() lists it with the other nightly clean-ups).
begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

-- Persona IDs (supabase/README.md).
create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000009'::uuid as admin,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator;
grant select on ids to authenticated;

-- A sign-in as Supabase's tokens carry it.
create function pg_temp.sign_in_as(user_id uuid) returns void
language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;

/* ---------- 1. Insert: own row only, staff only ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select lives_ok(
  $$ insert into public.staff_preferences (user_id, pinned_pages)
     values ((select moderator from ids), array['/staff/moderation']) $$,
  'allowed: staff_preferences_insert_own: a moderator starts their own row with a pin');
select throws_ok(
  $$ insert into public.staff_preferences (user_id) values ((select admin from ids)) $$,
  '42501', null,
  'denied: staff_preferences_insert_own: a moderator can''t start a row for someone else');

select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok(
  $$ insert into public.staff_preferences (user_id) values ((select adult_writer from ids)) $$,
  '42501', null,
  'a member can''t start a staff menu row');

/* ---------- 2. Select: own row only ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select is(
  (select pinned_pages from public.staff_preferences),
  array['/staff/moderation'],
  'allowed: staff_preferences_select_own: a moderator reads their own pins');

select pg_temp.sign_in_as((select admin from ids));
select is((select count(*)::integer from public.staff_preferences), 0,
  'denied: staff_preferences_select_own: an admin can''t read another staff member''s pins or recent records');

select pg_temp.sign_in_as((select adult_writer from ids));
select is((select count(*)::integer from public.staff_preferences), 0,
  'a member reads nothing');

/* ---------- 3. Update: own row only ---------- */

select pg_temp.sign_in_as((select admin from ids));
update public.staff_preferences set pinned_pages = '{}';
select pg_temp.sign_in_as((select moderator from ids));
select is(
  (select pinned_pages from public.staff_preferences),
  array['/staff/moderation'],
  'denied: staff_preferences_update_own: an admin can''t change another staff member''s pins');

select lives_ok(
  $$ update public.staff_preferences
     set pinned_pages = array['/staff/moderation', '/staff/users', '/staff/stories'] $$,
  'allowed: staff_preferences_update_own: a moderator changes their own pins');

/* ---------- 4. What a pin may be ---------- */

select throws_ok(
  $$ update public.staff_preferences set pinned_pages = array['/staff/a', '/staff/b', '/staff/c',
     '/staff/d', '/staff/e', '/staff/f', '/staff/g'] $$,
  '23514', null,
  'a seventh pin is refused');
select throws_ok(
  $$ update public.staff_preferences set pinned_pages = array['https://example.com/staff/x'] $$,
  '23514', null,
  'a pin to another site is refused');
select throws_ok(
  $$ update public.staff_preferences set pinned_pages = array['/staff/users', '/staff/users'] $$,
  '23514', null,
  'the same page pinned twice is refused');

/* ---------- 5. Recent records ---------- */

select lives_ok($$ select public.remember_staff_record('case', 'case-1') $$,
  'a moderator remembers an opened case');
select public.remember_staff_record('account', 'account-1');
select public.remember_staff_record('case', 'case-1');
select is(
  (select recent_records -> 0 ->> 'id' from public.staff_preferences),
  'case-1',
  'a record opened again moves to the top');
select is(
  (select jsonb_array_length(recent_records) from public.staff_preferences), 2,
  'a record opened again is listed once');

select public.remember_staff_record('story', 'story-' || number)
from generate_series(1, 10) as number;
select is(
  (select jsonb_array_length(recent_records) from public.staff_preferences), 8,
  'the recent list keeps the last 8 records');

select throws_ok($$ select public.remember_staff_record('message', 'm-1') $$, '23514', null,
  'an unknown kind of record is refused, so no message text or other kind can slip in');

select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok($$ select public.remember_staff_record('case', 'case-1') $$, '42501', null,
  'a member keeps no recent records');

/* ---------- 6. Forgotten after 30 days ---------- */

reset role;
update public.staff_preferences
set recent_records = jsonb_build_array(
  jsonb_build_object('kind', 'case', 'id', 'fresh', 'at', now() - interval '2 days'),
  jsonb_build_object('kind', 'case', 'id', 'old', 'at', now() - interval '31 days'))
where user_id = (select moderator from ids);

select is(public.purge_old_staff_recent_records(), 1,
  'the clean-up forgets the one record older than 30 days');
select is(
  (select recent_records -> 0 ->> 'id' from public.staff_preferences
   where user_id = (select moderator from ids)),
  'fresh',
  'a record from the last 30 days stays');

select * from finish();
rollback;
