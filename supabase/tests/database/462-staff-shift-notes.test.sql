-- Database tests for shift notes (story S1-E11-50).
-- What it proves:
-- - staff_shift_notes has RLS on, a 1 to 1,000 character body and a not-null writer;
-- - allowed: a moderator (on the rota) writes a note as themselves, support reads it, and the
--   writer fixes it within the hour;
-- - denied: a member and a content editor (not on the rota) neither read nor write notes; nobody
--   writes as someone else; another staff member can't change the note; the writer can't change
--   it after an hour; nobody deletes one;
-- - latest_staff_shift_note() gives the newest note with its writer's handle, and nothing to a
--   member;
-- - the retention job removes a note after 90 days and keeps a newer one.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

-- Persona IDs (supabase/seed.sql).
create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000009'::uuid as admin,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator,
  '00000000-0000-4000-8000-000000000011'::uuid as support,
  '00000000-0000-4000-8000-000000000012'::uuid as editor;
grant select on ids to authenticated;

-- A sign-in as Supabase's tokens carry it.
create function pg_temp.sign_in_as(user_id uuid) returns void
language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated')::text, true);
$$;

/* ---------- 1. The table ---------- */

select ok(
  (select relrowsecurity from pg_class where oid = 'public.staff_shift_notes'::regclass),
  'staff_shift_notes has row-level security on');
select col_not_null('public', 'staff_shift_notes', 'user_id', 'every note has a writer');

set local role authenticated;

/* ---------- 2. Writing and reading ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select lives_ok(
  $$ insert into public.staff_shift_notes (body) values ('Waiting on the police for case 42.') $$,
  'allowed: a moderator on the rota writes a note');
select is(
  (select user_id from public.staff_shift_notes where body like 'Waiting on the police%'),
  (select moderator from ids),
  'the note is the moderator''s own');
select throws_ok(
  $$ insert into public.staff_shift_notes (user_id, body)
     values ((select admin from ids), 'Written as the admin.') $$,
  '42501', null,
  'denied: nobody writes a note as someone else');
select throws_ok(
  $$ insert into public.staff_shift_notes (body) values (repeat('a', 1001)) $$,
  '23514', null,
  'a note over 1,000 characters is refused');
select throws_ok(
  $$ insert into public.staff_shift_notes (body) values ('   ') $$,
  '23514', null,
  'a blank note is refused');

select pg_temp.sign_in_as((select support from ids));
select is(
  (select count(*)::integer from public.staff_shift_notes), 1,
  'allowed: support, also on the rota, reads the note');

select pg_temp.sign_in_as((select adult_writer from ids));
select is_empty($$ select 1 from public.staff_shift_notes $$,
  'denied: a member reads no note');
select throws_ok(
  $$ insert into public.staff_shift_notes (body) values ('A member''s note.') $$,
  '42501', null,
  'denied: a member writes no note');
select is_empty($$ select 1 from public.latest_staff_shift_note() $$,
  'latest_staff_shift_note() gives a member nothing');

select pg_temp.sign_in_as((select editor from ids));
select is_empty($$ select 1 from public.staff_shift_notes $$,
  'denied: a content editor, not on the rota, reads no note');

/* ---------- 3. Changing a note ---------- */

select pg_temp.sign_in_as((select admin from ids));
update public.staff_shift_notes set body = 'Changed by the admin.';
select is(
  (select body from public.staff_shift_notes limit 1), 'Waiting on the police for case 42.',
  'denied: another staff member can''t change the note');
select throws_ok(
  $$ delete from public.staff_shift_notes $$,
  '42501', null,
  'denied: nobody deletes a note');

select pg_temp.sign_in_as((select moderator from ids));
update public.staff_shift_notes set body = 'Waiting on the police for case 42; the school replied.';
select is(
  (select body from public.staff_shift_notes limit 1),
  'Waiting on the police for case 42; the school replied.',
  'allowed: the writer fixes the note within the hour');
select results_eq(
  $$ select writer_handle, is_mine, can_edit from public.latest_staff_shift_note() $$,
  $$ values ('moderator'::text, true, true) $$,
  'latest_staff_shift_note() names the writer and lets them edit for now');

-- An hour and more later (moved back as the table's owner).
reset role;
update public.staff_shift_notes set created_at = now() - interval '2 hours';
set local role authenticated;
select pg_temp.sign_in_as((select moderator from ids));
update public.staff_shift_notes set body = 'Changed too late.';
select is(
  (select body from public.staff_shift_notes limit 1),
  'Waiting on the police for case 42; the school replied.',
  'denied: after an hour the writer can''t change the note');
select is(
  (select can_edit from public.latest_staff_shift_note()), false,
  'and the Today page no longer offers Edit');

/* ---------- 4. Retention ---------- */

reset role;
insert into public.staff_shift_notes (user_id, body, created_at)
values ((select moderator from ids), 'An old note.', now() - interval '91 days');
select public.purge_old_staff_records();
select is_empty($$ select 1 from public.staff_shift_notes where body = 'An old note.' $$,
  'the retention job removes a note after 90 days');
select is(
  (select count(*)::integer from public.staff_shift_notes), 1,
  'and keeps the newer note');

select * from finish();
rollback;
