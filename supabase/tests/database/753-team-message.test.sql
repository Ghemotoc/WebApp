-- Database tests for a message from the team on a safeguarding case (story S1-E10-41).
-- What it proves:
-- - with "No action" on a safeguarding case, staff with the permission send a message; the person
--   gets "You have a message from the team" and no notice of a decision, no statement, no sanction;
-- - without a message the person gets the notice of the decision, as before;
-- - on any other case a message with "No action" is never saved, and staff without the permission
--   are refused;
-- - the words live in one table only: not in the staff log, the case or the notification;
-- - policy case_messages_no_client: nobody reads the table itself; only the person reads the words, and deleting the message removes them for good;
-- - who reported hears the outcome and nothing about a message;
-- - only safeguarding staff see in the staff log and on the case that a message went;
-- - the words go after 90 days and with the account;
-- - the person's own data copy holds the message, a copy for a parent doesn't.
-- Personas: adult_writer (…01) reports, blocked (…16) and blocker (…15) are reported, moderator
-- (…10) has the safeguarding permission, admin (…09) reads the staff log without it. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select no_plan();

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;
-- The open case about a person's profile.
create function pg_temp.open_case(person_id uuid) returns uuid language sql security definer as $$
  select id from public.cases where item_id = person_id and status = 'open';
$$;
grant execute on function pg_temp.open_case(uuid) to authenticated;
create temporary table kept (name text primary key, value text) on commit drop;
grant all on kept to authenticated;

-- A clean slate for the two people: the seed's cases about them are closed, and no old notices.
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
  decided_by_user_id = '00000000-0000-4000-8000-000000000008'
where status = 'open' and user_id in ('00000000-0000-4000-8000-000000000015', '00000000-0000-4000-8000-000000000016');
delete from public.notifications where user_id in ('00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000015', '00000000-0000-4000-8000-000000000016');

update public.profiles set locale = 'de' where handle = 'blocked';

/* ---------- 1. A message with "No action" ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.report_item('profile', 'blocked', 'self_harm');
select pg_temp.as_postgres();
insert into kept values ('case', pg_temp.open_case('00000000-0000-4000-8000-000000000016'));

-- Somebody with the moderation role and no safeguarding permission.
delete from public.staff_permissions where user_id = '00000000-0000-4000-8000-000000000010' and permission = 'safeguarding';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok(
  $$ select public.admin_decide_case((select value::uuid from kept where name = 'case'), 'no_action', 'Note.', null, 'Kind words.') $$,
  '42501', null, 'staff without the safeguarding permission are refused');
select pg_temp.as_postgres();
insert into public.staff_permissions (user_id, permission) values ('00000000-0000-4000-8000-000000000010', 'safeguarding');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_support_contacts((select value::uuid from kept where name = 'case')) ->> 'language',
  'de', 'staff get the person''s language for the ready message');
select ok(public.admin_decide_case((select value::uuid from kept where name = 'case'), 'no_action', 'Note.', null, '  Kind words zebra.  '),
  'staff with the permission decide "No action" with a message');
select is((select sent_message from public.admin_case_actions((select value::uuid from kept where name = 'case'))), true,
  'the case shows that a message went');

select pg_temp.as_postgres();
select results_eq(
  $$ select kind::text, decision::text, is_required from public.notifications where user_id = '00000000-0000-4000-8000-000000000016' $$,
  $$ values ('team_message', null::text, true) $$, 'the person gets the message and no notice of a decision');
select is((select count(*)::integer from public.statements_of_reasons where case_id = (select value::uuid from kept where name = 'case'))
  + (select count(*)::integer from public.sanctions where case_id = (select value::uuid from kept where name = 'case')), 0,
  'it is no statement of reasons, no warning and no strike');
select is(public.email_delivery_for('00000000-0000-4000-8000-000000000016', 'team_message'), 'required', 'the email can''t be switched off');

/* ---------- 2. The words live in one place ---------- */

select is((select count(*)::integer from public.case_messages where words = 'Kind words zebra.'), 1, 'the words are saved once, trimmed');
select is((select count(*)::integer from public.audit_log where to_jsonb(audit_log)::text like '%zebra%')
  + (select count(*)::integer from public.case_actions where to_jsonb(case_actions)::text like '%zebra%')
  + (select count(*)::integer from public.cases where to_jsonb(cases)::text like '%zebra%')
  + (select count(*)::integer from public.notifications where to_jsonb(notifications)::text like '%zebra%')
  + (select count(*)::integer from public.email_outbox where to_jsonb(email_outbox)::text like '%zebra%'), 0,
  'and not in the staff log, the case, the notification or an email');

/* ---------- 3. Who reads what ---------- */

insert into kept select 'note', id from public.notifications where user_id = '00000000-0000-4000-8000-000000000016';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000016');
select is(public.my_team_message((select value::uuid from kept where name = 'note')) ->> 'words', 'Kind words zebra.', 'allowed: case_messages_no_client: the person reads their message through its function');
select is_empty($$ select * from public.case_messages $$, 'denied: case_messages_no_client: not the table itself, not even one''s own row');
select ok(public.my_data_export()::text like '%zebra%', 'their own data copy holds it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_team_message((select value::uuid from kept where name = 'note')), null, 'who reported can''t read it');
select public.delete_my_team_message((select value::uuid from kept where name = 'note'));
select pg_temp.as_postgres();
select is((select count(*)::integer from public.case_messages), 1, 'or delete it');
select ok((select string_agg(to_jsonb(notifications)::text, '') !~ 'message' from public.notifications
           where user_id = '00000000-0000-4000-8000-000000000001' and kind = 'report_outcome'),
  'and hears the outcome without a hint');

select is((select count(*)::integer from public.audit_log where action = 'case.message_sent'
  and target_id = (select value from kept where name = 'case')), 1, 'the staff log says that a message went');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is((select count(*)::integer from public.audit_log where action = 'case.message_sent'
  and target_id = (select value from kept where name = 'case')), 0,
  'denied: audit_log_select_admin: staff without the safeguarding permission don''t see it');
select ok((select count(*) from public.audit_log where action = 'case.decided') > 0, 'and still see the other rows');
select is_empty($$ select * from public.admin_search_audit_log('case.message_sent') $$, 'nor in the search');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
select is((select count(*)::integer from public.audit_log where action = 'case.message_sent'
  and target_id = (select value from kept where name = 'case')), 1, 'allowed: audit_log_select_admin: the owner, who has it');

/* ---------- 4. A copy for a parent ---------- */

select pg_temp.as_postgres();
select ok(public.export_tables_of('00000000-0000-4000-8000-000000000016')::text like '%zebra%', 'the tables of a copy hold the message');
select ok(public.export_without_team_messages(public.export_tables_of('00000000-0000-4000-8000-000000000016'))::text !~ 'zebra|team_message|case_messages',
  'a copy for a parent holds neither the words nor the notification, and no empty group that would tell');

insert into public.data_requests (reference, user_id, request_type, channel, received_on, due_on, identity,
  goes_to_parent, created_by_user_id, handled_by_user_id)
select reference, '00000000-0000-4000-8000-000000000016', 'copy', 'email', current_date,
  (current_date + interval '1 month')::date, 'confirmed', to_parent,
  '00000000-0000-4000-8000-000000000008', '00000000-0000-4000-8000-000000000008'
from (values ('D-751001', true)) as wanted (reference, to_parent);
insert into kept select reference, id from public.data_requests where reference like 'D-751%';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
select ok(public.admin_data_request_export((select value::uuid from kept where name = 'D-751001'))::text !~ 'zebra|team_message',
  'staff make a copy for a parent without it');
select is((select reason from public.audit_log where action = 'data_request.message_left_out'), 'goes_to_parent',
  'and the log says why, for safeguarding staff');
select is(public.admin_data_request_left_out((select value::uuid from kept where name = 'D-751001')), 'goes_to_parent',
  'and so does the request');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is((select count(*)::integer from public.audit_log where action = 'data_request.message_left_out'), 0, 'and for nobody else');
select is(public.admin_data_request_left_out((select value::uuid from kept where name = 'D-751001')), null,
  'on the request either');

/* ---------- 5. The person deletes it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000016');
select public.delete_my_team_message((select value::uuid from kept where name = 'note'));
select is(public.my_team_message((select value::uuid from kept where name = 'note')), null, 'after deleting it the person has no message');
select pg_temp.as_postgres();
select is((select count(*)::integer from public.case_messages) + (select count(*)::integer from public.notifications where kind = 'team_message'), 0,
  'and the words are gone for good');
select is((select sent_message from public.case_actions where case_id = (select value::uuid from kept where name = 'case')), true,
  'the case still says that a message went');

/* ---------- 6. Without a message, and on another case ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.report_item('profile', 'blocker', 'spam');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select public.admin_decide_case(pg_temp.open_case('00000000-0000-4000-8000-000000000015'), 'no_action', 'Note.', null, 'Words.');
select pg_temp.as_postgres();
select is((select count(*)::integer from public.case_messages), 0, 'a case that isn''t safeguarding saves no message');
select is((select string_agg(kind::text, ',') from public.notifications where user_id = '00000000-0000-4000-8000-000000000015'),
  'moderation_decision', 'and the person gets the notice as before');
update public.reports set created_at = created_at - interval '2 days' where user_id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.report_item('profile', 'blocked', 'self_harm');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select public.admin_decide_case(pg_temp.open_case('00000000-0000-4000-8000-000000000016'), 'no_action', 'Note.', null, '   ');
select pg_temp.as_postgres();
select is((select string_agg(kind::text, ',') from public.notifications where user_id = '00000000-0000-4000-8000-000000000016'),
  'moderation_decision', 'without a message the person gets the notice of the decision');

/* ---------- 7. Beside a record of a suspected picture ---------- */

select pg_temp.as_postgres();
update public.reports set created_at = created_at - interval '2 days' where user_id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.report_item('profile', 'blocked', 'self_harm');
select pg_temp.as_postgres();
insert into public.abuse_image_evidence (user_id, case_id, case_reference, picture_kind, uploaded_at, source, description, keep_until)
select user_id, id, reference, 'cover', now(), 'moderator', 'For the test.', now() + interval '1 day'
from public.cases where id = pg_temp.open_case('00000000-0000-4000-8000-000000000016');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok(
  $$ select public.admin_decide_case(pg_temp.open_case('00000000-0000-4000-8000-000000000016'), 'no_action', 'Note.', null, 'Words.') $$,
  '23514', null, 'a case with such a record sends no message here');
select pg_temp.as_postgres();

/* ---------- 8. 90 days ---------- */

insert into public.case_messages (user_id, case_id, words, created_at)
select user_id, id, 'Old words.', now() - interval '89 days' from public.cases
where item_id = '00000000-0000-4000-8000-000000000016' order by received_at desc limit 1;
select is(public.purge_old_case_messages(), 0, 'a message stays for 90 days');
update public.case_messages set created_at = now() - interval '91 days';
select is(public.purge_old_case_messages(), 1, 'and goes after them');
select is((select action from public.account_deletion_rules() where table_name = 'case_messages'), 'delete', 'it goes with the account too');

/* ---------- 9. The numbers in the ready message ---------- */

-- src/features/team-messages/lib/readyMessage.ts names which line of a country to take (SAFETY,
-- 1 January 2027). Each must be in the list, or the message quietly falls back to another line.
select is_empty(
  $$ select chosen.* from (values ('BR', '192'), ('NO', '113'), ('SG', '995'), ('ZA', '112'), ('US', '988'),
       ('FR', '3114'), ('BR', '188'), ('NO', '116 123'), ('IN', '14416'), ('SG', '1767'),
       ('IE', '1800 247 247'), ('AU', '13 11 14'), ('MX', '800 911 2000')) as chosen (country, number)
     where not exists (select 1 from public.safety_contacts
       where country_code = chosen.country and phone_number = chosen.number
         and kind in ('emergency', 'child_helpline', 'crisis_youth')) $$,
  'every number that the ready message asks for is in the list of support contacts');

select * from finish();
rollback;
