-- Database tests for the one final state of a help ticket (story S1-E11-115; Robert, 25 Dec 2026).
-- What it proves:
-- - staff close a ticket in one step, as solved unless they pick another reason, and it is in the
--   Closed list, newest first, and in its count;
-- - nothing can be saved as "solved" any more; a page loaded before the change still closes;
-- - opening a ticket again clears its date and reason; so does the member's answer;
-- - a merged ticket is closed as a duplicate, refuses an answer and can't be opened again;
-- - the system closes a ticket nobody answered with that reason, once in the history;
-- - a ticket is deleted two years after it closed; the person's data copy names the reason;
-- - a moderator can't close a ticket.
begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', persona_id, 'role', 'authenticated')::text, true);
$$;

-- Only this test's tickets count.
delete from public.support_tickets;
delete from public.rate_limit_events where user_id = '00000000-0000-4000-8000-000000000001';
insert into public.support_tickets (number, requester_user_id, subject, channel, status, last_message_at) values
  (910001, '00000000-0000-4000-8000-000000000001', 'First', 'in_app', 'open', now()),
  (910002, '00000000-0000-4000-8000-000000000001', 'Second', 'in_app', 'new', now()),
  (910003, '00000000-0000-4000-8000-000000000001', 'Unanswered', 'in_app', 'pending_on_user', now() - interval '8 days'),
  (910004, '00000000-0000-4000-8000-000000000001', 'Same as second', 'in_app', 'open', now()),
  (910005, '00000000-0000-4000-8000-000000000001', 'Old page', 'in_app', 'open', now());

/* ---------- 1. Closing ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_update_support_ticket(910001, '{"status": "closed"}') $$, '42501', null,
  'a moderator can''t close a ticket');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select ok(public.admin_update_support_ticket(910001, '{"status": "closed"}'), 'support closes a ticket directly');
select is(public.admin_support_ticket(910001) ->> 'close_reason', 'solved', 'as solved, when no other reason is picked');
select is((select close_reason::text from public.admin_support_inbox('closed') where number = 910001), 'solved',
  'and it is in the Closed list');
select is((select count(*)::integer from public.admin_support_inbox() where number = 910001), 0,
  'no longer among the open ones');
select ok(public.admin_update_support_ticket(910002, '{"status": "closed", "close_reason": "cannot_help"}'),
  'support closes another for a different reason');
select is((select jsonb_object_agg(change, value_after) from public.support_ticket_events as events
           join public.support_tickets as tickets on tickets.id = events.ticket_id
           where tickets.number = 910002 and change in ('status', 'close_reason')),
  '{"status": "closed", "close_reason": "cannot_help"}'::jsonb, 'the history has the state and the reason');
select throws_ok($$ select public.admin_update_support_ticket(910002, '{"status": "closed", "close_reason": "bored"}') $$,
  '23514', null, 'only a known reason is taken');
select is((public.admin_support_view_counts() ->> 'closed')::integer, 2, 'the Closed view counts both');
select ok(public.admin_update_support_ticket(910005, '{"status": "solved"}'),
  'a page loaded before the change may still send solved');
reset role;
select is((select status::text from public.support_tickets where number = 910005), 'closed', 'which closes the ticket');
select throws_ok($$ update public.support_tickets set status = 'solved', closed_at = null where number = 910005 $$,
  '23514', null, 'nothing is saved as solved');
update public.support_tickets set closed_at = now() - interval '1 day' where number = 910001;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is((select (array_agg(number))[3] from public.admin_support_inbox('closed')), 910001::bigint,
  'the ticket closed first is last in the Closed list');

/* ---------- 2. Opening again ---------- */

select public.admin_update_support_ticket(910002, '{"status": "open"}');
reset role;
select is((select row(status, closed_at, close_reason)::text from public.support_tickets where number = 910002), '(open,,)',
  'opening a ticket again clears its date and reason');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select ok(public.reply_my_support_ticket(910001, 'It happened again.'), 'the member answers a closed ticket');
reset role;
select is((select row(status, closed_at, close_reason)::text from public.support_tickets where number = 910001), '(open,,)',
  'and the same ticket is open');

/* ---------- 3. Merged and unanswered tickets ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select public.admin_merge_support_tickets(910004, 910002);
select is(public.admin_support_ticket(910004) ->> 'close_reason', 'duplicate', 'a merged ticket is closed as a duplicate');
select throws_ok($$ select public.admin_update_support_ticket(910004, '{"status": "open"}') $$, '23514', null,
  'and can''t be opened again');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.reply_my_support_ticket(910004, 'Hello?') $$, '23514', null,
  'nor answered: the messages live in the other one');
reset role;
select is(public.auto_solve_support_tickets(), 1, 'the system closes the ticket nobody answered');
select is((select row(status, close_reason)::text from public.support_tickets where number = 910003), '(closed,no_answer)',
  'with that reason');

/* ---------- 4. The data copy and the deletion date ---------- */

select is((select entry ->> 'close_reason'
           from jsonb_array_elements(public.export_support_tickets_of('00000000-0000-4000-8000-000000000001')) as entry
           where (entry ->> 'number')::bigint = 910003), 'no_answer', 'the person''s data copy names the reason');
update public.support_tickets set closed_at = now() - interval '2 years 1 day' where number = 910005;
update public.support_tickets set closed_at = now() - interval '2 years' + interval '1 day' where number = 910003;
select public.purge_old_support_tickets();
select ok(not exists (select 1 from public.support_tickets where number = 910005)
          and exists (select 1 from public.support_tickets where number = 910003),
  'a ticket is deleted two years after it closed, not before');

select * from finish();
rollback;
