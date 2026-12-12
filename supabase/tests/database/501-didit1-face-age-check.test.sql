-- Database tests for the Didit face age check (DIDIT-1; Robert, 11 Dec 2026; CLAUDE.md rules 1, 5).
-- What it proves:
-- - face_age_check_result(): a face and a date of birth match within 3 years; an adult date opens
--   Adult stories when the face looks 18 or over; a face below the country's joining age never
--   passes (16 in Australia);
-- - record_face_age_check(): only our server's signed payload counts; it decides from the date
--   of birth on file and stores only the result, its date and the method, never the estimate;
-- - a mismatch makes the account read-only, opens one manual age check and one support ticket
--   with an automatic reply (queued as an email), and never closes the account;
-- - account_state(): once the date-of-birth rules are on, only members in the
--   age_check_countries wait for an age check.
-- No new table or policy: support_ticket_messages gains a column and a wider check.
begin;

create extension if not exists pgtap with schema extensions;

select plan(38);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- A payload as server/age-check.ts signs it, with the test secret below.
create function pg_temp.signed(payload text) returns text language sql as $$
  select encode(extensions.hmac(payload, 'test-age-secret', 'sha256'), 'hex');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-age-secret', 'age_check_secret')
  where not exists (select 1 from vault.secrets where name = 'age_check_secret');
select vault.update_secret(id, 'test-age-secret') from vault.secrets where name = 'age_check_secret';

-- pending_check (…05) is 25 by year with no result: give it a full date (1 January of its year,
-- so its age is exactly 25 by the year) and a UK address.
update public.profiles
set birth_date = make_date(profiles.birth_year, 1, 1), country_code = 'GB'
where profiles.id = '00000000-0000-4000-8000-000000000005';

/* ---------- 1. The decision rules ---------- */

select is(public.face_age_check_result(25, 24, 13, 3, 18)::text, '18_or_over',
  'an adult date and a face that looks 18 or over open Adult stories');
select is(public.face_age_check_result(40, 19, 13, 3, 18)::text, '18_or_over',
  'an adult who looks young still passes as an adult once the face looks 18 or over');
select is(public.face_age_check_result(19, 17, 13, 3, 18)::text, '13_or_over',
  'an adult date with a face just under 18 matches, but Adult stories stay closed');
select is(public.face_age_check_result(25, 15, 13, 3, 18)::text, 'failed',
  'an adult date with a face 10 years younger doesn''t match');
select is(public.face_age_check_result(15, 17, 13, 3, 18)::text, '13_or_over',
  'a 15-year-old''s date with a face of 17 matches');
select is(public.face_age_check_result(14, 19, 13, 3, 18)::text, 'failed',
  'a 14-year-old''s date with a face of 19 doesn''t match');
select is(public.face_age_check_result(16, 15, 16, 3, 18)::text, 'failed',
  'in Australia a face under 16 never passes, even close to the date');
select is(public.face_age_check_result(17, 16, 16, 3, 18)::text, '13_or_over',
  'in Australia a face of 16 with a 17-year-old''s date matches');
select is(public.face_age_check_result(null, 20, 13, 3, 18)::text, 'failed',
  'with no age from the date there is nothing to match');

/* ---------- 2. Only our server records a face check ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.begin_age_check('didit-a', 18::smallint, pg_temp.signed('begin|didit-a|18')) ->> 'outcome', 'ok',
  'a signed start links a Didit session to the person');
select pg_temp.sign_out();
select throws_ok($$ select public.record_face_age_check('didit-a', 27, 'not-a-signature') $$,
  '42501', null, 'an unsigned face result is refused');
select throws_ok($$ select public.record_face_age_check('didit-a', 0, pg_temp.signed('face|didit-a|0')) $$,
  '23514', null, 'an age outside 1 to 120 is refused');
select is(public.record_face_age_check('didit-unknown', 27, pg_temp.signed('face|didit-unknown|27')) ->> 'outcome',
  'not_found', 'a session nobody started is forgotten');

/* ---------- 3. A match ---------- */

select is(public.record_face_age_check('didit-a', 27, pg_temp.signed('face|didit-a|27')) ->> 'result',
  '18_or_over', 'a face of 27 for a date of 25 passes as 18 or over');
reset role;
select is(
  (select age_check_result::text || ' ' || age_check_method::text from public.profiles
   where profiles.id = '00000000-0000-4000-8000-000000000005'),
  '18_or_over facial_estimation', 'only the result and the method reach the profile');
select is((select count(*)::integer from public.age_check_sessions where yoti_session_id = 'didit-a'), 0,
  'the session is forgotten once used');
select is(
  (select count(*)::integer from public.age_check_attempts
   where user_id = '00000000-0000-4000-8000-000000000005' and outcome = 'passed' and method = 'facial_estimation'),
  1, 'the attempt is kept for the history staff see');
select is(
  (select count(*)::integer from information_schema.columns
   where table_schema = 'public'
     and table_name in ('profiles', 'age_check_attempts', 'age_check_sessions', 'manual_age_checks')
     and column_name ilike '%estimat%'),
  0, 'no age check column keeps an estimated age (CLAUDE.md rule 5)');

/* ---------- 4. A mismatch ---------- */

update public.profiles set age_check_result = 'pending', age_checked_at = null, age_check_method = null
where profiles.id = '00000000-0000-4000-8000-000000000005';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.begin_age_check('didit-b', 18::smallint, pg_temp.signed('begin|didit-b|18')) ->> 'outcome', 'ok',
  'a second check can start');
select pg_temp.sign_out();
select is(public.record_face_age_check('didit-b', 14, pg_temp.signed('face|didit-b|14')) ->> 'result',
  'failed', 'a face of 14 for a date of 25 doesn''t match');
reset role;
select is(public.account_state('00000000-0000-4000-8000-000000000005')::text, 'age_check_failed',
  'the account can read but not write');
select ok((select deleted_at is null from public.profiles where id = '00000000-0000-4000-8000-000000000005'),
  'the account is never closed automatically');
select is(
  (select count(*)::integer from public.manual_age_checks
   where user_id = '00000000-0000-4000-8000-000000000005' and status = 'open'),
  1, 'a manual age check opens for staff');
select is(
  (select status::text || ' ' || priority::text || ' ' || category::text from public.support_tickets
   where requester_user_id = '00000000-0000-4000-8000-000000000005' and 'age-check' = any (tags)),
  'pending_on_user high account', 'a support ticket opens, waiting on the member');
select is(
  (select count(*)::integer from public.support_ticket_messages as messages
   join public.support_tickets as tickets on tickets.id = messages.ticket_id
   where tickets.requester_user_id = '00000000-0000-4000-8000-000000000005'
     and messages.kind = 'staff_reply' and messages.is_automatic and messages.author_user_id is null),
  1, 'its first message is the automatic request for proof of age');
select is(
  (select count(*)::integer from public.support_ticket_emails as emails
   join public.support_tickets as tickets on tickets.id = emails.ticket_id
   where tickets.requester_user_id = '00000000-0000-4000-8000-000000000005' and emails.kind = 'staff_reply'),
  1, 'the request goes out by email like any staff reply');

-- A second mismatch reuses the open request and ticket.
update public.profiles set age_check_result = 'pending' where profiles.id = '00000000-0000-4000-8000-000000000005';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.begin_age_check('didit-c', 18::smallint, pg_temp.signed('begin|didit-c|18')) ->> 'outcome', 'ok',
  'a third check can start after a mismatch');
select pg_temp.sign_out();
select is(public.record_face_age_check('didit-c', 14, pg_temp.signed('face|didit-c|14')) ->> 'result', 'failed',
  'the same mismatch again');
reset role;
select is(
  (select count(*)::integer from public.support_tickets
   where requester_user_id = '00000000-0000-4000-8000-000000000005' and 'age-check' = any (tags)),
  1, 'a second mismatch opens no second ticket');

/* ---------- 5. Who waits for an age check ---------- */

update public.feature_flags set is_enabled = true where key = 'date_of_birth_rules';
update public.feature_flags set is_enabled = false where key = 'adults_only';
update public.manual_age_checks set status = 'refused', decision_reason = 'test', decided_at = now()
where user_id = '00000000-0000-4000-8000-000000000005';
update public.profiles set age_check_result = 'pending' where profiles.id = '00000000-0000-4000-8000-000000000005';
select is(public.account_state('00000000-0000-4000-8000-000000000005')::text, 'age_check_pending',
  'with the date-of-birth rules on, a UK member waits for the age check');
update public.profiles set country_code = 'SE' where profiles.id = '00000000-0000-4000-8000-000000000005';
select isnt(public.account_state('00000000-0000-4000-8000-000000000005')::text, 'age_check_pending',
  'a member in Sweden needs no age check: the date of birth is enough');
update public.feature_flags set is_enabled = false where key = 'date_of_birth_rules';
select is(public.account_state('00000000-0000-4000-8000-000000000005')::text, 'age_check_pending',
  'with the rules still off, the old rule stands everywhere');

/* ---------- 6. An authorless reply must be automatic ---------- */

select throws_ok($$
  insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel)
  select id, 'staff_reply', null, 'Hello', 'in_app' from public.support_tickets
  where requester_user_id = '00000000-0000-4000-8000-000000000005' limit 1 $$,
  '23514', null, 'a staff reply with no author is refused unless the system wrote it');
select lives_ok($$
  insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, is_automatic)
  select id, 'staff_reply', null, 'Hello', 'in_app', true from public.support_tickets
  where requester_user_id = '00000000-0000-4000-8000-000000000005' limit 1 $$,
  'an automatic reply needs no author');

/* ---------- 7. The workflow line by country, and Brazil's rule ---------- */

update public.profiles set country_code = 'AU' where profiles.id = '00000000-0000-4000-8000-000000000005';
select is(public.face_check_minimum_age(
    (select profiles from public.profiles where id = '00000000-0000-4000-8000-000000000005')), 16,
  'an Australian face must look 16, Australia''s sign-up line, so the 16+ workflow starts');
update public.profiles set country_code = 'GB' where profiles.id = '00000000-0000-4000-8000-000000000005';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.my_age_check() ->> 'face_minimum_age', '13',
  'my_age_check() tells our server a UK face must look 13, so the 13+ workflow starts');
reset role;
select is((public.age_rule_for('BR', '')).country_code, 'BR', 'Brazil has its own rule now');
select is(array[(public.age_rule_for('BR', '')).minimum_age, (public.age_rule_for('BR', '')).parental_consent_below],
  array[13::smallint, 16::smallint], 'Brazil: from 13, a parent''s link under 16 (ECA Digital)');

select * from finish();
rollback;
