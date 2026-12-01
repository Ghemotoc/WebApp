-- Database tests for Find anything (story S1-E11-43).
-- What it proves (allowed and denied per role, criterion 6):
-- - admin_staff_search(): a visitor and a member are refused; under 2 characters finds nothing;
-- - an owner finds an account by username and pen name, a case by its reference (exact code
--   marked), a story by title, a ticket by number, a data request by reference;
-- - a moderator finds cases and accounts but no ticket or data request (support's and admin's
--   areas); support finds tickets and accounts but no case; the content editor finds nothing
--   at all (no area of these);
-- - a search by email shows the account with the email masked, is logged as a sensitive read,
--   and a search by an unknown email is logged too;
-- - at most 5 per group;
-- - admin_staff_recent_records(): labels the caller's recent records, leaves out one the role
--   can't open, and refuses a member.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

-- Persona IDs (supabase/README.md).
create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000008'::uuid as owner,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator,
  '00000000-0000-4000-8000-000000000011'::uuid as support,
  '00000000-0000-4000-8000-000000000012'::uuid as editor,
  (select email from auth.users where id = '00000000-0000-4000-8000-000000000001') as writer_email,
  public.mask_email((select email from auth.users
    where id = '00000000-0000-4000-8000-000000000001')) as writer_email_masked;
grant select on ids to authenticated, anon;

-- A ticket and a data request to find (the seed has none).
insert into public.support_tickets (number, requester_email, subject, channel)
values (945501, 'reader@example.com', 'Cannot change my pen name', 'email');
insert into public.data_requests (reference, user_id, request_type, channel, received_on, due_on,
  identity, created_by_user_id, handled_by_user_id)
select 'D-455001', adult_writer, 'copy', 'email', current_date, (current_date + interval '1 month')::date, 'not_needed',
  owner, owner
from ids;

-- A sign-in as Supabase's tokens carry it.
create function pg_temp.sign_in_as(user_id uuid) returns void
language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated')::text, true);
$$;

/* Which kinds a search returns, sorted, as one line. */
create function pg_temp.kinds_for(words text) returns text
language sql as $$
  select coalesce(string_agg(distinct found.kind, ',' order by found.kind), '')
  from public.admin_staff_search(words) as found;
$$;
grant execute on function pg_temp.kinds_for(text) to authenticated, anon;

/* ---------- 1. Who may search ---------- */

set local role anon;
select throws_ok($$ select * from public.admin_staff_search('adult') $$, '42501', null,
  'denied: a visitor can''t search');
set local role authenticated;
select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok($$ select * from public.admin_staff_search('adult') $$, '42501', null,
  'denied: a member can''t search');
select throws_ok($$ select * from public.admin_staff_recent_records() $$, '42501', null,
  'denied: a member keeps no recent records to list');

/* ---------- 2. The owner finds every kind ---------- */

select pg_temp.sign_in_as((select owner from ids));
select is((select count(*)::integer from public.admin_staff_search('a')), 0,
  'one character finds nothing');
select ok(exists (select 1 from public.admin_staff_search('adult_wr') as found
  where found.kind = 'account' and found.label = '@adult_writer'),
  'allowed: an owner finds an account by username');
select ok(exists (select 1 from public.admin_staff_search('Lia Scr') as found
  where found.kind = 'account' and found.label = '@adult_writer'),
  'an account is found by its pen name');
select ok(exists (select 1 from public.admin_staff_search('r-000001') as found
  where found.kind = 'case' and found.label = 'R-000001' and found.is_exact),
  'a case is found by its reference, marked as an exact code');
select ok(exists (select 1 from public.admin_staff_search('Fixed Radios') as found
  where found.kind = 'story'), 'a story is found by its title');
select ok(exists (select 1 from public.admin_staff_search('#945501') as found
  where found.kind = 'ticket' and found.record_id = '945501' and found.is_exact),
  'a ticket is found by its number');
select ok(exists (select 1 from public.admin_staff_search('D-455001') as found
  where found.kind = 'data_request' and found.is_exact),
  'a data request is found by its reference');
select ok((select max(group_size) from (
    select count(*) as group_size from public.admin_staff_search('R-0') as found
    group by found.kind) as groups) <= 5,
  'each group shows at most 5');

/* ---------- 3. Each role sees only its own areas ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select is(pg_temp.kinds_for('R-000001'), 'case', 'allowed: a moderator finds a case');
select is(pg_temp.kinds_for('945501'), '', 'denied: a moderator finds no support ticket');
select is(pg_temp.kinds_for('D-455001'), '', 'denied: a moderator finds no data request');

select pg_temp.sign_in_as((select support from ids));
select is(pg_temp.kinds_for('945501'), 'ticket', 'allowed: support finds a ticket');
select is(pg_temp.kinds_for('R-000001'), '', 'denied: support finds no case');

select pg_temp.sign_in_as((select editor from ids));
select is(pg_temp.kinds_for('adult_wr'), '', 'denied: the content editor finds no account');

/* ---------- 4. A search by email ---------- */

select pg_temp.sign_in_as((select support from ids));
select is(
  (select found.detail from public.admin_staff_search(
     (select writer_email from ids)) as found),
  (select writer_email_masked from ids),
  'allowed: a search by email shows the account with the email masked');
reset role;
select is((select count(*)::integer from public.audit_log
  where action = 'sensitive_read.account_found_by_email'
    and user_id = (select support from ids)
    and target_user_id = (select adult_writer from ids)), 1,
  'the search by email is logged as a sensitive read, naming the account');
set local role authenticated;
select pg_temp.sign_in_as((select support from ids));
select is((select count(*)::integer from public.admin_staff_search('nobody@example.com')), 0,
  'an unknown email finds nothing');
reset role;
select is((select count(*)::integer from public.audit_log
  where action = 'sensitive_read.email_search_no_match'
    and user_id = (select support from ids)), 1,
  'a search by an email that found nobody is logged too');

/* ---------- 5. Recent records, labelled ---------- */

insert into public.staff_preferences (user_id, recent_records)
select support, jsonb_build_array(
  jsonb_build_object('kind', 'ticket', 'id', '945501', 'at', now()),
  jsonb_build_object('kind', 'case', 'id', (select id::text from public.cases where reference = 'R-000001'), 'at', now()))
from ids;
set local role authenticated;
select pg_temp.sign_in_as((select support from ids));
select is(
  (select string_agg(recent.kind || ':' || recent.label, ', ')
   from public.admin_staff_recent_records() as recent),
  'ticket:Cannot change my pen name',
  'allowed: Recent labels each record, leaving out a case support may not open');

select * from finish();
rollback;
