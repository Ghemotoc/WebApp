-- Database tests for the limit on the public forms (story S1-E10-19, FORM-LIMIT-1; CLAUDE.md rule 1).
-- What it proves:
-- - under and at the limit a Contact us message is saved; over it, it is refused with 54000 and
--   nothing is saved; another address still gets through;
-- - capitals and spaces don't make an address new, and an hour later it may write again, until the
--   day's limit;
-- - one connection has its own limit across addresses, and a value of the wrong shape counts as none;
-- - each count takes a lock on its address and its connection, so two at once can't both pass;
-- - a notice and a removal order over the limit are still saved, the order still alerts the person on
--   call, and only the receipt is refused; a notice with no email counts nothing;
-- - the spellings of one inbox share a count, and a count that breaks never undoes a report;
-- - the table holds hashes only, nobody reads it through the Data API, and the clean-up empties it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(41);

-- The two secrets our server signs with, as they are set by hand in Vault.
select vault.create_secret('test-contact-secret', 'support_ticket_secret')
  where not exists (select 1 from vault.secrets where name = 'support_ticket_secret');
select vault.update_secret(id, 'test-contact-secret') from vault.secrets where name = 'support_ticket_secret';
select vault.create_secret('test-notice-secret', 'public_notice_secret')
  where not exists (select 1 from vault.secrets where name = 'public_notice_secret');
select vault.update_secret(id, 'test-notice-secret') from vault.secrets where name = 'public_notice_secret';

delete from public.public_form_sends;
update public.settings set value = '2'::jsonb where key = 'public_form_hourly_limit_address';
update public.settings set value = '3'::jsonb where key = 'public_form_daily_limit_address';
update public.settings set value = '4'::jsonb where key = 'public_form_hourly_limit_sender';
update public.settings set value = '5'::jsonb where key = 'public_form_daily_limit_sender';

/** Sends one signed Contact us message, as our server does. */
create function pg_temp.write_to_us(email text, sender text default null) returns bigint language sql as $$
  select public.submit_contact_ticket(payload, encode(extensions.hmac(payload, 'test-contact-secret', 'sha256'), 'hex'))
  from (select json_build_object('topic', 'question', 'message', 'Limit test', 'email', email,
    'language', 'en', 'sentAt', now(), 'senderKey', sender)::text as payload) as message;
$$;
/** Sends one signed notice or order; returns the whole answer. */
create function pg_temp.report(kind text, email text, sender text default null)
returns table (notice_reference text, received_at timestamptz, receipt_allowed boolean) language sql as $$
  select answer.* from (select json_build_object('kind', kind,
      'reason', case when email is null then 'child_sexual_content' else 'copyright' end,
      'contentUrl', 'https://elsewhere.example/limit', 'explanation', 'Limit test',
      'notifierName', case when email is null then null else 'Ana' end, 'notifierEmail', email,
      'authorityName', case kind when 'removal_order' then 'Test authority' end,
      'goodFaith', true, 'language', 'en', 'senderKey', sender)::text as payload) as message
  cross join lateral public.submit_public_notice(message.payload,
    encode(extensions.hmac(message.payload, 'test-notice-secret', 'sha256'), 'hex')) as answer;
$$;

/* ---------- 1. Contact us: one address ---------- */

set local role anon;
select lives_ok($$ select pg_temp.write_to_us('one@example.test') $$, 'the first message is saved');
select lives_ok($$ select pg_temp.write_to_us(' ONE@Example.test ') $$, 'so is the one that reaches the limit');
select throws_ok($$ select pg_temp.write_to_us('one@example.test') $$, '54000', null,
  'the next one is refused, and capitals and spaces didn''t make the address new');
select lives_ok($$ select pg_temp.write_to_us('two@example.test') $$, 'another address still gets through');
reset role;
select is((select count(*)::integer from public.support_tickets where lower(btrim(requester_email)) = 'one@example.test'), 2,
  'the refused message left no ticket');
select is((select count(*)::integer from public.public_form_sends where form_name = 'contact'), 3,
  'and wasn''t counted');

/* ---------- 2. An hour later, and the day's limit ---------- */

update public.public_form_sends set created_at = now() - interval '61 minutes';
select lives_ok($$ select pg_temp.write_to_us('one@example.test') $$, 'an hour later the address may write again');
select throws_ok($$ select pg_temp.write_to_us('one@example.test') $$, '54000', null, 'until the day''s limit');
update public.public_form_sends set created_at = now() - interval '25 hours';
select lives_ok($$ select pg_temp.write_to_us('one@example.test') $$, 'a day later it may write again');

/* ---------- 3. One connection, many addresses ---------- */

delete from public.public_form_sends;
select lives_ok(format('select pg_temp.write_to_us(%L, %L)', 'c' || n || '@example.test', repeat('a', 64)),
  'connection a, address ' || n) from generate_series(1, 4) as n;
select throws_ok(format('select pg_temp.write_to_us(%L, %L)', 'c5@example.test', repeat('a', 64)), '54000', null,
  'the fifth address from one connection is refused');
select lives_ok(format('select pg_temp.write_to_us(%L, %L)', 'c5@example.test', repeat('b', 64)),
  'another connection still gets through');
select lives_ok($$ select pg_temp.write_to_us('c6@example.test', 'not a scrambled value') $$,
  'a value of the wrong shape doesn''t stop a message');
select is((select count(*)::integer from public.public_form_sends where sender_key is null), 1,
  'and is kept as no connection at all');
update public.public_form_sends set created_at = now() - interval '61 minutes';
select lives_ok(format('select pg_temp.write_to_us(%L, %L)', 'c7@example.test', repeat('a', 64)),
  'an hour later the connection may write again');
select throws_ok(format('select pg_temp.write_to_us(%L, %L)', 'c8@example.test', repeat('a', 64)), '54000', null,
  'until its day''s limit');

/* ---------- 4. Two at the same moment ---------- */

delete from public.public_form_sends;
select is((select count(*)::integer from pg_locks where locktype = 'advisory' and pid = pg_backend_pid()
    and (classid::bigint << 32 | objid::bigint) in (
      hashtextextended('form-address:report' || public.public_form_address_key('report', 'lock@example.test'), 0),
      hashtextextended('form-sender:report' || repeat('c', 64), 0))), 0,
  'before a count nothing is locked');
select ok(public.take_public_form_send('report', 'lock@example.test', repeat('c', 64)), 'one count');
select is((select count(*)::integer from pg_locks where locktype = 'advisory' and pid = pg_backend_pid()
    and (classid::bigint << 32 | objid::bigint) in (
      hashtextextended('form-address:report' || public.public_form_address_key('report', 'lock@example.test'), 0),
      hashtextextended('form-sender:report' || repeat('c', 64), 0))), 2,
  'holds a lock on its address and its connection until it is saved, so the next one waits');

/* ---------- 5. The report form never refuses a report ---------- */

set local role anon;
select is((select receipt_allowed from pg_temp.report('notice', 'ana@example.test')), true,
  'the first notice sends its receipt');
select is((select receipt_allowed from pg_temp.report('notice', 'Ana@example.test')), true,
  'so does the second');
create temporary table third_notice on commit drop as select * from pg_temp.report('notice', 'ana@example.test');
create temporary table late_order on commit drop as select * from pg_temp.report('removal_order', 'ana@example.test');
create temporary table no_email on commit drop as select * from pg_temp.report('notice', null);
select is((select receipt_allowed from third_notice), false, 'the third one doesn''t');
select is((select receipt_allowed from late_order), false, 'nor does a removal order past the limit');
select is((select receipt_allowed from no_email), true, 'a notice with no email has nothing to refuse');
reset role;
select is((select count(*)::integer from public.public_notices
           where reference in ((select notice_reference from third_notice), (select notice_reference from late_order))), 2,
  'both are saved all the same');
select is((select count(*)::integer from public.on_call_alerts join public.public_notices
             on public_notices.id = on_call_alerts.notice_id
           where public_notices.reference = (select notice_reference from late_order)), 1,
  'and the order alerts the person on call');
select is((select count(*)::integer from public.public_form_sends where form_name = 'report'), 3,
  'only the messages whose receipt left were counted');

/* ---------- 6. One inbox, many spellings; a count that breaks ---------- */

select is(public.public_form_inbox(' Ana.Pop+news@Googlemail.com '), 'anapop@gmail.com',
  'Gmail''s dots, plus words and second name reach the same inbox');
select is(public.public_form_inbox('ana.pop+news@example.test'), 'ana.pop@example.test',
  'elsewhere the dots are part of the name, and only the plus words go');
delete from public.public_form_sends;
select public.take_public_form_send('contact', 'spell+1@example.test', null);
select public.take_public_form_send('contact', 'spell+2@example.test', null);
select is(public.take_public_form_send('contact', 'spell@example.test', null), false,
  'so plus words don''t give one inbox more receipts');
update public.settings set value = '"many"'::jsonb where key = 'public_form_hourly_limit_address';
create temporary table broken_count on commit drop as select * from pg_temp.report('removal_order', 'bea@example.test');
select is((select receipt_allowed from broken_count), false, 'when the count itself breaks, no receipt leaves');
select is((select count(*)::integer from public.on_call_alerts join public.public_notices
             on public_notices.id = on_call_alerts.notice_id
           where public_notices.reference = (select notice_reference from broken_count)), 1,
  'but the removal order is saved and alerts the person on call');
update public.settings set value = '2'::jsonb where key = 'public_form_hourly_limit_address';
delete from public.public_form_sends;
insert into public.public_form_sends (form_name, address_key)
  values ('report', public.public_form_address_key('report', 'ana@example.test')),
         ('report', public.public_form_address_key('report', 'lock@example.test'));

/* ---------- 7. What is kept, and who reads it ---------- */

select ok((select bool_and(address_key ~ '^[0-9a-f]{64}$' and address_key <> public.hash_email('ana@example.test'))
           from public.public_form_sends), 'addresses are kept as keyed hashes only');
set local role service_role;
select isnt_empty($$ select id from public.public_form_sends $$,
  'allowed: public_form_sends_select_service: the service role reads the counts');
set local role anon;
select throws_ok($$ select id from public.public_form_sends $$, '42501', null,
  'denied: public_form_sends_select_service: a visitor can''t');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000008", "role": "authenticated"}', true);
select throws_ok($$ select id from public.public_form_sends $$, '42501', null,
  'denied: public_form_sends_select_service: nor can anyone signed in, staff included');
select throws_ok($$ select public.take_public_form_send('contact', 'x@example.test', null) $$, '42501', null,
  'nobody counts a message by calling the function directly');
reset role;
update public.public_form_sends set created_at = now() - interval '25 hours' where address_key
  = public.public_form_address_key('report', 'lock@example.test');
select is(public.purge_public_form_sends(), 1, 'the nightly clean-up deletes what is over a day old and keeps the rest');

select * from finish();
rollback;
