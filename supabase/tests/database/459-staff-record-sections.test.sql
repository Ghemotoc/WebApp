-- Database tests for the remembered record page sections (story S1-E11-48).
-- What it proves:
-- - staff_preferences.record_sections starts empty and can't be left empty;
-- - the shape check takes {kind: {section: true|false}} and refuses an unknown kind, a value that
--   isn't open or closed, an odd section name and more than 20 sections;
-- - allowed: a moderator saves their own sections and reads them back (the S1-E11-42 policies);
-- - denied: another staff member neither sees nor changes them, and a member can't start a row.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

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

/* ---------- 1. The column and its shape ---------- */

select col_not_null('public', 'staff_preferences', 'record_sections',
  'record_sections can never be empty');
-- col_default_is would read the expected value as JSON, so compare the stored expression instead.
select is(
  (select column_default from information_schema.columns
    where table_schema = 'public' and table_name = 'staff_preferences'
      and column_name = 'record_sections'),
  '''{}''::jsonb',
  'nobody has chosen anything until they fold a section');
select ok(public.record_sections_are_valid(
    '{"case": {"history": false, "decide": true}, "account": {}}'::jsonb),
  'open and closed sections of known kinds pass');
select ok(not public.record_sections_are_valid('{"recipe": {"history": true}}'::jsonb),
  'an unknown kind of record is refused');
select ok(not public.record_sections_are_valid('{"case": {"history": "yes"}}'::jsonb),
  'a value other than open or closed is refused');
select ok(not public.record_sections_are_valid('{"case": {"History Section": true}}'::jsonb),
  'a section name with capitals or spaces is refused');
select ok(not public.record_sections_are_valid(
    jsonb_build_object('case', (select jsonb_object_agg('s' || n, true)
      from generate_series(1, 21) as n))),
  'more than 20 sections for one kind is refused');

set local role authenticated;

/* ---------- 2. Allowed: one's own sections ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select lives_ok(
  $$ insert into public.staff_preferences (user_id, record_sections)
     values ((select moderator from ids), '{"case": {"history": true}}'::jsonb)
     on conflict (user_id) do update set record_sections = excluded.record_sections $$,
  'allowed: a moderator keeps Account history open on cases');
select is(
  (select record_sections from public.staff_preferences where user_id = (select moderator from ids)),
  '{"case": {"history": true}}'::jsonb,
  'allowed: the moderator reads their own sections back');

/* ---------- 3. Denied: someone else's sections ---------- */

select pg_temp.sign_in_as((select admin from ids));
select is(
  (select count(*)::int from public.staff_preferences where user_id = (select moderator from ids)),
  0,
  'denied: an admin sees nothing of the moderator''s sections');
update public.staff_preferences set record_sections = '{}'::jsonb
  where user_id = (select moderator from ids);
select pg_temp.sign_in_as((select moderator from ids));
select is(
  (select record_sections from public.staff_preferences where user_id = (select moderator from ids)),
  '{"case": {"history": true}}'::jsonb,
  'denied: the admin''s change reached no row, so the sections stay as the moderator left them');

select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok(
  $$ insert into public.staff_preferences (user_id, record_sections)
     values ((select adult_writer from ids), '{}'::jsonb) $$,
  '42501', null,
  'denied: a member can''t start a staff preferences row');

select * from finish();
rollback;
