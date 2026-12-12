-- Database tests for PARENTNAME-1: the parent or guardian emails and pages call the member by the
-- pen name they chose, otherwise @username, never a real name (Robert, 11 Dec 2026).
-- What it proves:
-- - called_name() gives the pen name, or @username when there is none;
-- - called_name() is internal: visitors and members can't run it;
-- - the parent's consent page (parental_consent_request) sends "name" beside "handle";
-- - every function that feeds a parent email or page returns a "name" key.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

/* ---------- 1. The rule ---------- */

-- kid_14_waiting (…04) has no pen name in seed.sql.
update public.profiles set pen_name = null where id = '00000000-0000-4000-8000-000000000004';
select is(public.called_name('00000000-0000-4000-8000-000000000004'), '@kid_14_waiting',
  'without a pen name the member is @username');

update public.profiles set pen_name = 'Mara Writes' where id = '00000000-0000-4000-8000-000000000004';
select is(public.called_name('00000000-0000-4000-8000-000000000004'), 'Mara Writes',
  'with a pen name the member is called by it');

/* ---------- 2. Internal only ---------- */

set local role anon;
select throws_ok($$ select public.called_name('00000000-0000-4000-8000-000000000004') $$, '42501',
  null, 'a visitor can''t run called_name()');
reset role;
set local role authenticated;
select throws_ok($$ select public.called_name('00000000-0000-4000-8000-000000000004') $$, '42501',
  null, 'a member can''t run called_name()');
reset role;

/* ---------- 3. The parent's page ---------- */

set local role anon;
select is(public.parental_consent_request('seed-kid-14-waiting-consent') ->> 'name', 'Mara Writes',
  'the parent''s consent page calls the writer by their pen name');
select is(public.parental_consent_request('seed-kid-14-waiting-consent') ->> 'handle', 'kid_14_waiting',
  'and still sends the username, for older email wording');
reset role;

/* ---------- 4. Every function behind a parent email or page sends "name" ---------- */

select is(
  (select count(*)::int from pg_proc
   where pronamespace = 'public'::regnamespace
     and proname in ('begin_parental_consent', 'answer_parental_consent', 'parental_consent_request',
                     'begin_spotlight_request', 'answer_spotlight_consent', 'parental_spotlight_request',
                     'data_request_parent_email', 'data_request_parent_link')
     and prosrc like '%''name''%'),
  8, 'the eight functions behind parent emails and pages all return a "name" key');

select is(
  (select count(*)::int from pg_proc
   where pronamespace = 'public'::regnamespace
     and proname in ('begin_parental_consent', 'answer_parental_consent', 'parental_consent_request',
                     'begin_spotlight_request', 'answer_spotlight_consent', 'parental_spotlight_request',
                     'data_request_parent_email', 'data_request_parent_link')
     and prosrc like '%''handle''%'),
  8, 'and they keep the "handle" key, so admin wording that still uses {{handle}} works');

select * from finish();
rollback;
