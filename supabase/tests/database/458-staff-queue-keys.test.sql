-- Database tests for the queue keys switch (story S1-E11-46).
-- What it proves:
-- - staff_preferences.queue_keys_on is on by default and can't be left empty;
-- - allowed: a moderator turns their own keys off and reads it back (the S1-E11-42 policies);
-- - denied: another staff member neither sees that choice nor changes it, and a member can't
--   start a row to hold one.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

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

/* ---------- 1. The column ---------- */

select col_not_null('public', 'staff_preferences', 'queue_keys_on',
  'queue_keys_on can never be empty');
select col_default_is('public', 'staff_preferences', 'queue_keys_on', 'true',
  'the keys are on until a person turns them off');

set local role authenticated;

/* ---------- 2. Allowed: one's own switch ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select lives_ok(
  $$ insert into public.staff_preferences (user_id, queue_keys_on)
     values ((select moderator from ids), false)
     on conflict (user_id) do update set queue_keys_on = excluded.queue_keys_on $$,
  'allowed: a moderator turns their own queue keys off');
select is(
  (select queue_keys_on from public.staff_preferences where user_id = (select moderator from ids)),
  false,
  'allowed: the moderator reads their own choice back');

/* ---------- 3. Denied: someone else's switch ---------- */

select pg_temp.sign_in_as((select admin from ids));
select is(
  (select count(*)::int from public.staff_preferences where user_id = (select moderator from ids)),
  0,
  'denied: an admin sees nothing of the moderator''s choice');
update public.staff_preferences set queue_keys_on = true
  where user_id = (select moderator from ids);
select pg_temp.sign_in_as((select moderator from ids));
select is(
  (select queue_keys_on from public.staff_preferences where user_id = (select moderator from ids)),
  false,
  'denied: the admin''s change reached no row, so the keys stay off');

select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok(
  $$ insert into public.staff_preferences (user_id, queue_keys_on)
     values ((select adult_writer from ids), false) $$,
  '42501', null,
  'denied: a member can''t start a staff preferences row');

select * from finish();
rollback;
