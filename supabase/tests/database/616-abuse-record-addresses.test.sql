-- Database tests for the addresses in the record of a suspected child sexual abuse image
-- (S1-E10-23; Nora, SAFETY, 23 Dec 2026; approved by Robert, 23 Dec 2026).
-- What it proves:
-- - with the switch off nothing is copied, and the press works as before;
-- - with it on, the scrambled sign-up address and the last session's address are kept before the ban;
-- - a match by the picture check copies them only once a person closes the account;
-- - an account with neither says "none held";
-- - nobody reads the table directly, and only safeguarding staff get the addresses, with a log line
--   that carries no address;
-- - after 12 months they go, with the scrambled upload address, unless a legal hold carries a police
--   request made in that time;
-- - a reversed decision deletes them, or the end of a police request does (S1-E10-29);
-- - a session without a date never stops the record.
begin;

create extension if not exists pgtap with schema extensions;

select plan(39);

-- A fresh password sign-in, as Supabase's tokens carry it in "amr": staff changes need one.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
-- The SQLSTATE and the hint a statement raises, as "23514:hint", or null.
create function pg_temp.problem(statement text) returns text language plpgsql as $$
declare
  found_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_hint = pg_exception_hint;
  return sqlstate || ':' || coalesce(found_hint, '');
end;
$$;
-- A payload as server/abuse-image.ts makes it, and its signature with the test secret.
create function pg_temp.payload(picture uuid, seconds_ago integer default 0, purpose text default 'abuse_image')
returns text language sql as $$
  select jsonb_build_object('purpose', purpose, 'pictureId', picture, 'fileSha256', repeat('c', 64),
    'issuedAt', extract(epoch from now())::bigint - seconds_ago)::text;
$$;
create function pg_temp.signed(body text) returns text language sql as $$
  select encode(extensions.hmac(body, 'test-signup-secret', 'sha256'), 'hex');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';

-- As on the live site: uploads on, no check before a picture shows.
update public.feature_flags set is_enabled = true where key = 'picture_uploads';
update public.feature_flags set is_enabled = false where key = 'picture_check';

create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from named where label = wanted $$;
-- Presses "Sexual image of a minor" on a picture's case, as the server does.
create function pg_temp.press(wanted text) returns jsonb language sql as $$
  select public.admin_reject_abuse_image(pg_temp.id_of('c' || wanted), 'A drawing of a child.', 'We removed it.',
    'We closed your account.', 'Clear case.', pg_temp.payload(pg_temp.id_of('p' || wanted)),
    pg_temp.signed(pg_temp.payload(pg_temp.id_of('p' || wanted))));
$$;
-- The addresses the case page gets.
create function pg_temp.shown(wanted text) returns jsonb language sql as $$
  select public.admin_abuse_image_evidence(pg_temp.id_of('c' || wanted)) -> 'addresses';
$$;
-- The whole answer the case page gets.
create function pg_temp.evidence(wanted text) returns jsonb language sql as $$
  select public.admin_abuse_image_evidence(pg_temp.id_of('c' || wanted));
$$;
-- A case's reference, whoever asks.
create function pg_temp.reference_of(wanted text) returns text language sql security definer as $$
  select reference from public.cases where id = (select id from named where label = 'c' || wanted);
$$;
-- The record behind a picture's case, whoever asks.
create function pg_temp.record_of(wanted text) returns uuid language sql security definer as $$
  select id from public.abuse_image_evidence where case_id = (select id from named where label = 'c' || wanted);
$$;
-- How many address rows a record has, read past row-level security.
create function pg_temp.kept(wanted text) returns integer language sql security definer as $$
  select count(*)::integer from public.abuse_image_addresses where evidence_id = pg_temp.record_of(wanted);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- One picture each: 1 adult_writer (switch off), 2 blocker and 3 blocked (addresses), 4 teen_17 (none held),
-- 5 blocker again (a second case, after the ban), 6 failed_check (a match by the picture check).
insert into public.picture_checks (user_id, bucket, path, kind)
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid, 'avatars', 'r616/' || n || '.png', 'avatar'
  from (values (1, '01'), (2, '15'), (3, '16'), (4, '02'), (5, '15'), (6, '06')) as pictures (n, persona);
insert into named select 'p' || substr(path, 6, 1), id from public.picture_checks where path like 'r616/%';
select pg_temp.sign_in('03');
select public.report_item('picture', id::text, 'child_sexual_content') from named where label like 'p%';
reset role;
insert into named select 'c' || substr(label, 2, 1), cases.id from named
  join public.cases on cases.item_type = 'picture' and cases.item_id = named.id where label like 'p%';

delete from auth.sessions where user_id in (select user_id from public.picture_checks where path like 'r616/%');
delete from public.sign_up_ips where user_id in (select user_id from public.picture_checks where path like 'r616/%');
insert into auth.sessions (id, user_id, created_at, updated_at, refreshed_at, ip)
  select gen_random_uuid(), user_id, now() - interval '9 days', now() - interval '9 days', null, '203.0.113.7'::inet
  from public.picture_checks where path in ('r616/1.png', 'r616/2.png', 'r616/3.png', 'r616/6.png');
-- blocker also has a newer session, and one without an address.
insert into auth.sessions (id, user_id, created_at, updated_at, refreshed_at, ip) values
  (gen_random_uuid(), '00000000-0000-4000-8000-000000000015', now() - interval '20 days', now() - interval '20 days',
    (now() - interval '1 day') at time zone 'UTC', '203.0.113.99'),
  (gen_random_uuid(), '00000000-0000-4000-8000-000000000015', now(), now(), null, null);
-- teen_17 has only a session without any date.
insert into auth.sessions (id, user_id, created_at, updated_at, refreshed_at, ip)
  values (gen_random_uuid(), '00000000-0000-4000-8000-000000000002', null, null, null, '203.0.113.55');
insert into public.sign_up_ips (user_id, ip_scrambled, ip_period)
  select user_id, repeat('d', 64), '2026-12' from public.picture_checks where path in ('r616/2.png', 'r616/3.png');

/* ---------- 1. The switch is off ---------- */

select is((select is_enabled from public.feature_flags where key = 'abuse_image_addresses'), false,
  'the switch starts off');
select pg_temp.sign_in('10');
select is(pg_temp.press('1') ->> 'accountClosed', 'true', 'with the switch off the press works as before');
select is(pg_temp.kept('1'), 0, 'and copies no address');
select is(pg_temp.shown('1'), 'null'::jsonb, 'so the case page shows none');

/* ---------- 2. The switch is on ---------- */

reset role;
update public.feature_flags set is_enabled = true where key = 'abuse_image_addresses';
update public.picture_checks set uploader_ip_scrambled = repeat('e', 64), uploader_ip_period = '2026-12'
  where path in ('r616/2.png', 'r616/3.png');
select pg_temp.sign_in('10');
select is(pg_temp.press('2') ->> 'accountClosed', 'true', 'the press closes the account');
select is(pg_temp.shown('2') ->> 'signUpIpScrambled', repeat('d', 64),
  'allowed: abuse_image_addresses_no_client: safeguarding staff read the sign-up address through the function that logs it');
select is(pg_temp.shown('2') ->> 'signUpIpPeriod', '2026-12', 'with its month');
select is(pg_temp.shown('2') ->> 'sessionIp', '203.0.113.99', 'and the address of the session used last');
select is((pg_temp.shown('2') ->> 'sessionIpAt')::timestamptz, now() - interval '1 day', 'with when it was used');
select is(pg_temp.shown('2') ->> 'sessionIpNote', 'session address, may not be the upload address',
  'labelled for the police');
select is(public.admin_build_evidence_pack(pg_temp.id_of('c2'), 'For the police.')
  #>> '{item,content,abuse_image_evidence,addresses,sessionIp}', '203.0.113.99', 'the evidence pack carries it');
reset role;
select is((select count(*)::integer from auth.sessions where user_id = '00000000-0000-4000-8000-000000000015'), 0,
  'the sessions are gone with the ban');
select is((select count(*)::integer from public.audit_log
           where to_jsonb(audit_log)::text ~ '203\.0\.113|dddddddd|eeeeeeee'), 0, 'no address is in the audit log');

select pg_temp.sign_in('10');
select is(pg_temp.press('4') ->> 'accountClosed', 'true', 'an account with no address held closes as well');
select is(pg_temp.kept('4'), 1, 'its record says so');
select is(pg_temp.shown('4') ->> 'sessionIp' is null and pg_temp.shown('4') ->> 'signUpIpScrambled' is null, true,
  'with neither address');
select is(pg_temp.evidence('4') ->> 'addressesInCase', null, 'and no other case to look in');
reset role;
delete from public.sign_up_ips where user_id = '00000000-0000-4000-8000-000000000015';
select pg_temp.sign_in('10');
select pg_temp.press('5');
select is(pg_temp.evidence('5') ->> 'addressesInCase', pg_temp.reference_of('2'),
  'a second case about the same person names the case that holds the addresses');
select is(public.admin_build_evidence_pack(pg_temp.id_of('c5'), 'For the police.')
    #>> '{item,content,abuse_image_evidence,addresses_note}',
  'This record lacks an address. Case ' || pg_temp.reference_of('2') || ' holds one for this account.',
  'and so does its evidence pack');
select is(pg_temp.evidence('2') ->> 'addressesInCase', null, 'the first case needs no such line');

-- A match by the picture check: the record comes first, and a person closes the account later.
reset role;
select public.record_abuse_image_evidence(picture_checks, cases, 'known_image_match', 'A match.', null)
  from public.picture_checks, public.cases
  where picture_checks.path = 'r616/6.png' and cases.id = pg_temp.id_of('c6');
select is(pg_temp.kept('6'), 0, 'a match alone copies no address');
select public.close_account_for_abuse_image(cases, 'A clear match.', 'We closed your account.')
  from public.cases where id = pg_temp.id_of('c6');
select is(pg_temp.kept('6'), 1, 'closing the account after a match keeps them before the sessions go');
select pg_temp.sign_in('10');

/* ---------- 3. Who sees them ---------- */

select is((select count(*)::integer from public.abuse_image_addresses), 0,
  'denied: abuse_image_addresses_no_client: safeguarding staff can''t read the table past the log');
select is((select count(*)::integer from public.abuse_image_evidence), 0,
  'denied: abuse_image_evidence_no_client: nor the record itself, which holds the upload address');
select pg_temp.sign_in('09');
select is(pg_temp.problem($$select public.admin_abuse_image_evidence(pg_temp.id_of('c2'))$$), '42501:',
  'denied: staff without the safeguarding permission see no address');

/* ---------- 4. Twelve months ---------- */

select pg_temp.sign_in('10');
select pg_temp.press('3');
select is(pg_temp.problem($$select public.admin_set_evidence_hold(pg_temp.record_of('2'), true, 'Asked.', current_date)$$),
  '23514:police_request_incomplete', 'a police request needs who asked and their reference');
select is(pg_temp.problem($$select public.admin_set_evidence_hold(pg_temp.record_of('2'), true, 'Asked.', current_date + 1,
  'Police', 'K-1')$$), '23514:police_request_incomplete', 'and a day that is not in the future');
select public.admin_set_evidence_hold(pg_temp.record_of('2'), true, 'The police asked.', current_date, 'Police, Cluj', 'K-1');
select is(public.admin_abuse_image_evidence(pg_temp.id_of('c2')) #>> '{policeRequest,reference}', 'K-1',
  'the record shows the police request');
select is((pg_temp.evidence('2') ->> 'addressesHeld')::boolean, true, 'which keeps the addresses until the hold is lifted');
-- A hold without a police request keeps the record, not the addresses.
select public.admin_set_evidence_hold(pg_temp.record_of('3'), true, 'Waiting for the lawyer.');
select is((pg_temp.evidence('3') ->> 'addressesHeld')::boolean, false, 'a hold without a police request doesn''t');
reset role;
select is(public.purge_abuse_image_addresses(), 0, 'nothing goes before the 12 months');
update public.abuse_image_evidence set reported_at = now() - interval '13 months', police_requested_on =
  case when police_requested_on is not null then current_date - 100 end
  where id in (pg_temp.record_of('2'), pg_temp.record_of('3'));
select is(public.purge_abuse_image_evidence(), 1, 'the nightly job clears the one without a police request');
select results_eq($$ select pg_temp.kept('3'), uploader_ip_scrambled is null, uploader_ip_period is null, file_sha256 is not null
    from public.abuse_image_evidence where id = pg_temp.record_of('3') $$,
  $$ values (0, true, true, true) $$, 'its addresses are gone, the upload address too, and the rest stays');
select results_eq($$ select pg_temp.kept('2'), uploader_ip_scrambled is not null
    from public.abuse_image_evidence where id = pg_temp.record_of('2') $$,
  $$ values (1, true) $$, 'the one the police asked for in time keeps all of them');
update public.abuse_image_evidence set police_requested_on = current_date where id = pg_temp.record_of('2');
select is(public.purge_abuse_image_addresses(), 1, 'a police request after the 12 months keeps nothing');

/* ---------- 5. A reversed decision ---------- */

update public.abuse_image_evidence set reported_at = now() where id = pg_temp.record_of('2');
select public.keep_abuse_image_addresses(pg_temp.record_of('2'));
select is(pg_temp.kept('2') + pg_temp.kept('4'), 2, 'two records hold a row');
-- Someone else than the first decider reverses, so nothing has to be confirmed. The police have the report
-- first, because the uploader may still read the account (S1-E10-29).
select pg_temp.sign_in('08');
select public.admin_log_referral(pg_temp.id_of('c4'), 'Police', is_police_report => true);
select public.admin_reverse_abuse_image_decision(pg_temp.id_of('c4'), 'other_uploader', 'Someone else.');
select is(pg_temp.kept('4'), 1, 'when someone else uploaded it the addresses stay, because they lead to that person');
select public.admin_reverse_abuse_image_decision(pg_temp.id_of('c2'), 'not_abuse_image', 'A drawing.');
select is(pg_temp.kept('2'), 1, 'a police request keeps them, also after the decision changed');
select public.admin_set_evidence_hold(pg_temp.record_of('2'), false, 'The police have finished.');
select is(pg_temp.kept('2'), 0, 'and they go when that hold is lifted');
reset role;

select * from finish();
rollback;
