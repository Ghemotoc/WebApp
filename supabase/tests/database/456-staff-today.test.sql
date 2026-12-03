-- Database tests for Today (story S1-E11-44).
-- What it proves (allowed and denied per role, criterion 6):
-- - staff_today() and staff_today_last_closed(): a visitor and a member are refused;
-- - a moderator sees cases with the open removal order first and a Claim action, but no support
--   ticket and no data request;
-- - support sees the ticket and no case; the content editor sees nothing at all;
-- - the owner sees the data request with its legal deadline, and at most 50 rows;
-- - a manual age check shows no year of birth; the last close time answers for an empty list.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

-- Persona IDs (supabase/README.md).
create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000008'::uuid as owner,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator,
  '00000000-0000-4000-8000-000000000011'::uuid as support,
  '00000000-0000-4000-8000-000000000012'::uuid as editor;
grant select on ids to authenticated, anon;

-- A ticket, a data request and a manual age check to wait (the seed has none).
insert into public.support_tickets (number, requester_email, subject, channel)
values (945601, 'reader@example.com', 'Cannot change my pen name', 'email');
insert into public.data_requests (reference, user_id, request_type, channel, received_on, due_on,
  identity, created_by_user_id, handled_by_user_id)
select 'D-456001', adult_writer, 'copy', 'email', current_date, (current_date + interval '1 month')::date,
  'not_needed', owner, owner
from ids;
insert into public.manual_age_checks (user_id) select adult_writer from ids;

-- A sign-in as Supabase's tokens carry it.
create function pg_temp.sign_in_as(user_id uuid) returns void
language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated')::text, true);
$$;

/* Which kinds Today lists, sorted, as one line. */
create function pg_temp.today_kinds() returns text
language sql as $$
  select coalesce(string_agg(distinct today.kind, ',' order by today.kind), '')
  from public.staff_today() as today;
$$;
grant execute on function pg_temp.today_kinds() to authenticated, anon;

/* ---------- 1. Who may see Today ---------- */

set local role anon;
select throws_ok($$ select * from public.staff_today() $$, '42501', null,
  'denied: a visitor can''t see Today');
set local role authenticated;
select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok($$ select * from public.staff_today() $$, '42501', null,
  'denied: a member can''t see Today');
select throws_ok($$ select public.staff_today_last_closed() $$, '42501', null,
  'denied: a member can''t ask when Today last closed');

/* ---------- 2. A moderator ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select ok((select bool_and(today.kind in ('case', 'picture', 'mail', 'appeal', 'age_check'))
    from public.staff_today() as today),
  'allowed: a moderator sees only moderation, appeals and age checks');
select is((select today.label from public.staff_today() as today limit 1), 'TCO-0001',
  'the open removal order comes first');
select ok((select today.is_removal_order from public.staff_today() as today limit 1),
  'the removal order is marked as one');
select ok(exists (select 1 from public.staff_today() as today
    where today.kind = 'case' and today.action = 'claim'),
  'a case nobody holds offers Claim');
select ok(not exists (select 1 from public.staff_today() as today where today.kind = 'ticket'),
  'denied: a moderator sees no support ticket');
select ok(not exists (select 1 from public.staff_today() as today where today.kind = 'data_request'),
  'denied: a moderator sees no data request');

/* ---------- 3. Support and the content editor ---------- */

select pg_temp.sign_in_as((select support from ids));
select ok(exists (select 1 from public.staff_today() as today
    where today.kind = 'ticket' and today.record_id = '945601' and today.label = '#945601'),
  'allowed: support sees the waiting ticket');
select ok(not exists (select 1 from public.staff_today() as today where today.kind = 'case'),
  'denied: support sees no case');
select pg_temp.sign_in_as((select editor from ids));
select is(pg_temp.today_kinds(), '', 'denied: the content editor sees nothing waiting');

/* ---------- 4. The owner ---------- */

select pg_temp.sign_in_as((select owner from ids));
select ok(exists (select 1 from public.staff_today() as today
    where today.kind = 'data_request' and today.label = 'D-456001'
      and today.deadline_at > now() + interval '27 days'),
  'allowed: the owner sees the data request with its legal deadline');
select ok((select count(*) from public.staff_today()) <= 50, 'Today lists at most 50 items');
select ok(exists (select 1 from public.staff_today() as today
    where today.kind = 'age_check' and today.label is null and today.detail is null),
  'a manual age check shows that it waits, with no year of birth');
select ok(public.staff_today_last_closed() is not null,
  'allowed: the owner learns when an item last closed');

select * from finish();
rollback;
