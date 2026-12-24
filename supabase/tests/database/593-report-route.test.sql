-- Database tests for the report route and suspected abuse images (S1-E10-18 and S1-E10-20,
-- REPORT-1; Nora, SAFETY, briefs of 22 and 23 Dec 2026).
-- What it proves, with picture uploads on and the picture check off, as on the live site:
-- - a picture someone reports reaches the queue, Today and the numbers, whoever uploaded it and
--   whoever reports it: 14, 14 waiting for a parent, 17 and adult;
-- - the press hides the picture first, refuses a record without the file's hash, then keeps the
--   hash, removes the picture, closes the account and lists the file for deletion;
-- - the uploader hears nothing before the police report or 24 hours, longer only on a recorded
--   request from the police, and then gets one statement for the picture and one for the account;
-- - another reason or new words are saved, raise the case and move it to safeguarding;
-- - a pause on reporting never stops a report about danger;
-- - unmatched public notices, hidden safeguarding cases and missing permissions show to staff;
-- - the report dialog learns which uploaded pictures an item shows.
begin;

create extension if not exists pgtap with schema extensions;

select plan(85);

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
-- The reference of the first report about a picture: members can't read other rows of reports.
create function pg_temp.first_reference(picture uuid) returns text language sql security definer as $$
  select reference from public.reports where item_id = picture order by created_at, reference limit 1;
$$;
-- The numbers the caller's staff front page shows.
create function pg_temp.number_of(counted text) returns integer language sql as $$
  select (public.staff_dashboard() -> 'moderation' ->> counted)::integer;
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
grant execute on function pg_temp.id_of(text) to anon, authenticated;

-- Four uploaded pictures by adult_writer (…01) and one by blocker (…15), added as the upload does.
insert into public.picture_checks (user_id, bucket, path, kind)
  select '00000000-0000-4000-8000-000000000001', 'avatars', 'r593/' || n || '.png', 'avatar'
  from generate_series(1, 5) as n;
insert into named select 'p' || substr(path, 6, 1), id from public.picture_checks where path like 'r593/%';
insert into storage.objects (bucket_id, name, owner_id) values
  ('avatars', 'r593/1.png', '00000000-0000-4000-8000-000000000001');

select is((select array_agg(distinct status::text || coalesce(file_sha256, ' without a hash'))
           from public.picture_checks where path like 'r593/%'), array['passed without a hash'],
  'with the check off a picture shows at once and nobody kept its hash');

/* ---------- 1. A reported picture reaches staff, whoever reports it ---------- */

select pg_temp.sign_in('10');
create temporary table before_reports as
  select pg_temp.number_of('waiting') as waiting, pg_temp.number_of('overdue') as overdue, pg_temp.number_of('pictures') as pictures;

select pg_temp.sign_in('03');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p1')::text, 'spam')), null,
  'a 14-year-old reports a picture');
select pg_temp.sign_in('04');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p2')::text, 'child_sexual_content')), null,
  'a 14-year-old waiting for a parent reports a picture');
select pg_temp.sign_in('02');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p3')::text, 'harassment')), null,
  'a 17-year-old reports a picture');
select pg_temp.sign_in('15');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p4')::text, 'other')), null,
  'an adult reports a picture');
reset role;
insert into named select 'c' || substr(label, 2, 1), cases.id from named
  join public.cases on cases.item_type = 'picture' and cases.item_id = named.id where label like 'p%';

select pg_temp.sign_in('10');
select is(pg_temp.number_of('waiting') - (select waiting from before_reports), 4,
  'the four pictures count as waiting');
select is(pg_temp.number_of('pictures') - (select pictures from before_reports), 0,
  'and not as pictures the check held');
select is((select count(*)::integer from public.staff_today() where kind = 'case'
           and record_id in (select id::text from named where label like 'c%')), 4,
  'all four are on Today, as cases: Pictures to check lists only what the check held');
select is((select count(*)::integer from public.cases where id in (select id from named where label like 'c%')
           and deadline_at <= received_at + interval '24 hours'), 4, 'each with a same-day deadline');
reset role;
update public.cases set deadline_at = now() - interval '1 hour' where id = pg_temp.id_of('c4');
select pg_temp.sign_in('10');
select is(pg_temp.number_of('overdue') - (select overdue from before_reports), 1,
  'a reported picture past its deadline counts as overdue');
select is(pg_temp.number_of('safeguardingWaiting'), 0, 'safeguarding staff see the cases, not the count line');
select pg_temp.sign_in('09');
select is(pg_temp.number_of('safeguardingWaiting') >= 1, true,
  'someone without the permission learns how many safeguarding cases wait');
select is((select count(*)::integer from public.staff_today() where record_id = pg_temp.id_of('c2')::text), 0,
  'and never which');

/* ---------- 2. Another report is never lost ---------- */

select pg_temp.sign_in('03');
select is((select report_reference from public.report_item('picture', pg_temp.id_of('p1')::text, 'spam')),
  pg_temp.first_reference(pg_temp.id_of('p1')),
  'the same report again gives the same reference');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p1')::text, 'child_sexual_content')),
  pg_temp.first_reference(pg_temp.id_of('p1')),
  'a graver reason from the same person is saved as a new report');
reset role;
select results_eq(
  $$ select top_reason::text, is_safeguarding, report_count from public.cases where id = pg_temp.id_of('c1') $$,
  $$ values ('child_sexual_content', true, 2) $$,
  'it joins the open case, moves it to safeguarding and shows the graver reason first');
select pg_temp.sign_in('03');
select isnt((select report_reference from public.report_item('picture', pg_temp.id_of('p1')::text, 'child_sexual_content', 'Look at the corner.')),
  null, 'new words with the same reason are saved');
reset role;
select is((select report_count from public.cases where id = pg_temp.id_of('c1')), 3, 'and reach the case');

-- A decided case: a later report opens a new one.
insert into public.picture_checks (user_id, bucket, path, kind) values
  ('00000000-0000-4000-8000-000000000001', 'avatars', 'r593/6.png', 'avatar');
insert into named select 'p6', id from public.picture_checks where path = 'r593/6.png';
select pg_temp.sign_in('02');
select public.report_item('picture', pg_temp.id_of('p6')::text, 'spam');
select pg_temp.sign_in('10');
select public.admin_decide_case((select id from public.cases where item_id = pg_temp.id_of('p6')), 'no_action', 'Looks fine.');
select pg_temp.sign_in('02');
select public.report_item('picture', pg_temp.id_of('p6')::text, 'child_sexual_content');
reset role;
select results_eq(
  $$ select status::text, is_safeguarding from public.cases where item_id = pg_temp.id_of('p6') order by status::text $$,
  $$ values ('decided', false), ('open', true) $$,
  'after a closed case a graver report opens a new one');

/* ---------- 3. A pause on reporting ---------- */

insert into public.sanctions (user_id, kind, applied_by_user_id, note, ends_at) values
  ('00000000-0000-4000-8000-000000000015', 'reporting_pause', '00000000-0000-4000-8000-000000000010', 'Test.', now() + interval '7 days');
select pg_temp.sign_in('15');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'spam')$$), '55000:',
  'a paused member can''t report spam');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'illegal_content')$$), '55000:',
  'nor illegal content in general');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'child_sexual_content')$$), null,
  'but always sexual content involving a minor');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'threat_to_minor')$$), null,
  'a threat to a minor');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'self_harm')$$), null,
  'self-harm');
select is(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'terrorism')$$), null,
  'and terrorism');
reset role;
update public.settings set value = '1'::jsonb where key = 'report_hourly_limit';
select pg_temp.sign_in('15');
select matches(pg_temp.problem($$select public.report_item('picture', pg_temp.id_of('p5')::text, 'terrorism', 'More.')$$), '^54000',
  'the hourly limit still holds');
reset role;
update public.settings set value = '20'::jsonb where key = 'report_hourly_limit';

/* ---------- 4. The press: hide first, then the record ---------- */

select pg_temp.sign_in('01');
select is(pg_temp.problem($$select public.admin_hide_abuse_image(pg_temp.id_of('c1'))$$), '42501:not_picture_reviewer',
  'a member can''t hide a picture');
select pg_temp.sign_in('09');
select is(pg_temp.problem($$select public.admin_hide_abuse_image(pg_temp.id_of('c1'))$$), '42501:',
  'nor a picture reviewer without the safeguarding permission, on a safeguarding case');
select pg_temp.sign_in('10');
select is(public.admin_hide_abuse_image(pg_temp.id_of('c1')) - 'pictureId',
  '{"bucket": "avatars", "path": "r593/1.png", "hasHash": false}'::jsonb,
  'a reviewer with both permissions hides a reported picture and learns no hash was kept');
select is(public.picture_is_visible('avatars', 'r593/1.png'), false, 'nobody sees it from that moment');
select is(pg_temp.problem($$select public.admin_hide_abuse_image(pg_temp.id_of('c1'))$$), null, 'pressing again is safe');
select is(pg_temp.problem($$select public.admin_reject_abuse_image(pg_temp.id_of('c1'), 'A photo.', 'Removed.', 'Closed.', 'Clear.')$$),
  '23514:file_hash_missing', 'no hash, no record');
select is(pg_temp.problem($$select public.admin_reject_abuse_image(pg_temp.id_of('c1'), 'A photo.', 'Removed.', 'Closed.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p1')), repeat('0', 64))$$), '23514:file_hash_missing', 'nor with a wrong signature');
select is(pg_temp.problem($$select public.admin_reject_abuse_image(pg_temp.id_of('c1'), 'A photo.', 'Removed.', 'Closed.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p2')), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p2'))))$$), '23514:file_hash_missing',
  'nor with the hash of another picture');
select is(pg_temp.problem($$select public.admin_reject_abuse_image(pg_temp.id_of('c1'), 'A photo.', 'Removed.', 'Closed.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p1'), 700), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p1'), 700)))$$), '23514:file_hash_missing',
  'nor with an old one');
reset role;
select is(public.picture_is_visible('avatars', 'r593/1.png'), false, 'after a failed record the picture stays hidden');
select is((select count(*)::integer from public.storage_files_to_sweep(1000) where name = 'r593/1.png'), 0,
  'and its file is kept');
select is((select status::text from public.cases where id = pg_temp.id_of('c1')), 'open', 'and the case waits for another try');
select pg_temp.sign_in('10');
select is(public.admin_reject_abuse_image(pg_temp.id_of('c1'), 'A photo of a child.', 'We removed a picture.', 'We closed the account.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p1')), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p1')))),
  '{"accountClosed": true, "uploaderIsStaff": false}'::jsonb, 'with the server''s signed hash the record is written');
reset role;
select results_eq(
  $$ select file_sha256, uploader_ip_scrambled, description from public.abuse_image_evidence where picture_id = pg_temp.id_of('p1') $$,
  $$ values (repeat('c', 64), null::text, 'A photo of a child.') $$, 'the evidence holds the hash; the IP address is not recorded');
select is((select before_values ->> 'status' from public.audit_log
           where action = 'picture.rejected' and target_id = pg_temp.id_of('p1')::text), 'passed',
  'the log keeps the status the picture really had');
select is((select count(*)::integer from public.storage_files_to_sweep(1000) where name = 'r593/1.png'), 1, 'the file is on the sweep list');
select is(public.account_state('00000000-0000-4000-8000-000000000001')::text, 'banned', 'the account is closed');

/* ---------- 5. When the uploader hears ---------- */

create function pg_temp.told() returns integer language sql security definer as $$
  select (select count(*)::integer from public.statements_of_reasons where user_id = '00000000-0000-4000-8000-000000000001' and created_at >= now())
    + (select count(*)::integer from public.notifications where user_id = '00000000-0000-4000-8000-000000000001'
         and kind = 'moderation_decision' and created_at >= now() and case_id = pg_temp.id_of('c1'));
$$;
select is(pg_temp.told(), 0, 'the uploader hears nothing yet');
select is(public.release_due_abuse_image_notices(), 0, 'the job sends nothing before the 24 hours');
select pg_temp.sign_in('01');
select is((select count(*)::integer from public.abuse_image_notices), 0,
  'denied: abuse_image_notices_select_safeguarding: the uploader can''t read the waiting notice');
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.abuse_image_notices where case_id = pg_temp.id_of('c1')), 1,
  'allowed: abuse_image_notices_select_safeguarding: safeguarding staff read it');
select is((select count(*)::integer from public.staff_today() where kind = 'police_report' and record_id = pg_temp.id_of('c1')::text), 1,
  'Today says the police report is missing');
select is(pg_temp.problem($$select public.admin_hold_abuse_image_notice(pg_temp.id_of('c1'), 'Swedish police', ' ', current_date + 30)$$), '23514:',
  'waiting longer needs the police''s reference');
select is(pg_temp.problem($$select public.admin_hold_abuse_image_notice(pg_temp.id_of('c1'), 'Swedish police', 'K-1', current_date + 400)$$), '23514:',
  'and an end date within six months');
select is(public.admin_hold_abuse_image_notice(pg_temp.id_of('c1'), 'Swedish police', 'K-1', current_date + 30), true,
  'a recorded request holds the notice');
select public.admin_log_referral(pg_temp.id_of('c1'), 'Swedish police', 'K-1', is_police_report => true);
reset role;
update public.abuse_image_notices set due_at = now() - interval '1 minute' where case_id = pg_temp.id_of('c1');
select public.release_due_abuse_image_notices();
select is(pg_temp.told(), 0, 'with it neither the report nor the 24 hours send the notice');
update public.abuse_image_notices set police_hold_until = current_date - 2 where case_id = pg_temp.id_of('c1');
select is(public.release_due_abuse_image_notices(), 1, 'past the end date the notice leaves');
select is(pg_temp.told(), 4, 'one statement and one notification each for the picture and the account');
select is((select count(*)::integer from public.statements_of_reasons where created_at >= now() and facts ilike '%police%'), 0,
  'and nothing says the police were told');
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.staff_today() where kind = 'police_report' and record_id = pg_temp.id_of('c1')::text), 0,
  'a logged report leaves Today');
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c1')) #>> '{notice,isWaiting}'), 'false', 'the case page shows the notice left');
reset role;
select is((select count(*)::integer from public.audit_log where action = 'safeguarding.abuse_image_evidence_viewed'
           and target_user_id = '00000000-0000-4000-8000-000000000001'), 1, 'opening the record is logged');

-- A second picture by the closed account: no police report, so 24 hours send the notice.
select pg_temp.sign_in('10');
select public.admin_log_referral(pg_temp.id_of('c2'), 'A children''s helpline');
select public.admin_hide_abuse_image(pg_temp.id_of('c2'));
select is(public.admin_reject_abuse_image(pg_temp.id_of('c2'), 'A drawing.', 'We removed a picture.', 'We closed the account.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p2')), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p2')))) ->> 'accountClosed', 'true',
  'an account closed before is answered as closed (S1-E10-28)');
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c2')) #>> '{notice,isWaiting}'), 'true',
  'a helpline logged before the press doesn''t send the notice');
select public.admin_log_referral(pg_temp.id_of('c2'), 'Another helpline', 'H-2');
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c2')) #>> '{notice,isWaiting}'), 'true',
  'nor does one logged after it');
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c2')) ->> 'policeReported'), 'false',
  'and neither counts as the police report');
select is((select count(*)::integer from public.staff_today() where kind = 'police_report' and record_id = pg_temp.id_of('c2')::text), 1,
  'so Today still asks for the police report');
select is((select jsonb_agg(referral -> 'is_police_report') from jsonb_array_elements(public.admin_case_referrals(pg_temp.id_of('c2'))) as referral),
  '[false, false]'::jsonb, 'the log shows neither as the police report');
reset role;
update public.abuse_image_notices set due_at = now() - interval '1 minute' where case_id = pg_temp.id_of('c2');
update public.abuse_image_evidence set reported_at = now() - interval '25 hours' where picture_id = pg_temp.id_of('p2');
select is(public.release_due_abuse_image_notices(), 1, 'after 24 hours the notice leaves without a police report');
select is((select count(*)::integer from public.statements_of_reasons where case_id = pg_temp.id_of('c2')), 1,
  'the picture''s statement goes out even when the account was closed before');
select pg_temp.sign_in('10');
select is((select deadline_at < now() from public.staff_today() where kind = 'police_report' and record_id = pg_temp.id_of('c2')::text), true,
  'and Today shows the missing police report as overdue');
select is(pg_temp.problem($$select public.admin_reject_picture(pg_temp.id_of('c3'), 'sexual_image_of_minor', 'x', 'x')$$),
  '23514:use_abuse_image_step', 'the ordinary rejection refuses the minor reason');

-- The police first, then the press: the notice leaves with the press.
select public.admin_log_referral(pg_temp.id_of('c4'), 'Swedish police', 'K-4', null, true);
select public.admin_hide_abuse_image(pg_temp.id_of('c4'));
select public.admin_reject_abuse_image(pg_temp.id_of('c4'), 'A drawing.', 'We removed a picture.', 'We closed the account.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p4')), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p4'))));
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c4')) #>> '{notice,isWaiting}'), 'false',
  'a police report logged before the press sends the notice at the press');
select is((public.admin_abuse_image_evidence(pg_temp.id_of('c4')) ->> 'policeReported'), 'true', 'and counts as the police report');
select is((select count(*)::integer from public.staff_today() where kind = 'police_report' and record_id = pg_temp.id_of('c4')::text), 0,
  'and Today has nothing to ask');
reset role;
select is((select after_values ->> 'is_police_report' from public.audit_log
           where action = 'safeguarding.referred' and after_values ->> 'case_id' = pg_temp.id_of('c4')::text), 'true', 'the log says so');
select hasnt_function('public', 'admin_log_referral', array['uuid', 'text', 'text', 'text'],
  'only the version with the tick exists');
select is(has_function_privilege('authenticated', 'public.is_reported_to_police(uuid)', 'execute'), false,
  'a member can''t ask whether a case was reported to the police');

-- A staff uploader: their account can't be closed here, and the answer says so.
insert into public.staff_roles (user_id, role) values ('00000000-0000-4000-8000-000000000015', 'support');
insert into public.picture_checks (user_id, bucket, path, kind)
  values ('00000000-0000-4000-8000-000000000015', 'avatars', 'r593/9.png', 'avatar');
insert into named select 'p9', id from public.picture_checks where path = 'r593/9.png';
select pg_temp.sign_in('02');
select public.report_item('picture', pg_temp.id_of('p9')::text, 'child_sexual_content');
reset role;
insert into named select 'c9', id from public.cases where item_type = 'picture' and item_id = pg_temp.id_of('p9');
select pg_temp.sign_in('10');
select public.admin_hide_abuse_image(pg_temp.id_of('c9'));
select is(public.admin_reject_abuse_image(pg_temp.id_of('c9'), 'A photo.', 'We removed a picture.', 'We closed the account.', 'Clear.',
    pg_temp.payload(pg_temp.id_of('p9')), pg_temp.signed(pg_temp.payload(pg_temp.id_of('p9')))),
  '{"accountClosed": false, "uploaderIsStaff": true}'::jsonb, 'a staff uploader''s account stays open and the answer says so');
reset role;
select is((select account_message from public.abuse_image_notices where case_id = pg_temp.id_of('c9')), null,
  'and their notice doesn''t say that it is closed');
select pg_temp.sign_in('10');

/* ---------- 6. Public notices, permissions and the dialog's pictures ---------- */

create temporary table before_notices as select pg_temp.number_of('waiting') as waiting, pg_temp.number_of('overdue') as overdue;
reset role;
insert into public.public_notices (kind, reason, content_url, explanation, notifier_name, notifier_email, good_faith_confirmed, reference, received_at)
  values ('notice', 'hate', 'https://example.org/x', 'Test.', 'Test', 'notifier@example.org', true, 'N-593', now() - interval '30 hours');
select pg_temp.sign_in('10');
select is((select deadline_at < now() from public.staff_today() where kind = 'notice' and label = 'N-593'), true,
  'a public notice nobody matched is on Today with a same-day deadline');
select results_eq(
  $$ select pg_temp.number_of('waiting') - waiting, pg_temp.number_of('overdue') - overdue from before_notices $$,
  $$ values (1, 1) $$, 'and counts as waiting and overdue');
select is(pg_temp.problem($$select public.staff_permission_gaps()$$), '42501:', 'a moderator can''t ask who holds what');
select pg_temp.sign_in('08');
select is(public.staff_permission_gaps(), '{}'::public.staff_permission[], 'with both permissions held nothing is missing');
reset role;
delete from public.staff_permissions where permission in ('safeguarding', 'picture_review');
select pg_temp.sign_in('08');
select is(public.staff_permission_gaps(), array['safeguarding', 'picture_review']::public.staff_permission[],
  'without them Roles names both');
reset role;
update public.profiles set avatar_picture_id = pg_temp.id_of('p3') where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('02');
select results_eq($$ select picture_id, picture_kind::text from public.reportable_pictures('profile', 'adult_writer') $$,
  $$ values (pg_temp.id_of('p3'), 'avatar') $$, 'the dialog learns a profile''s uploaded picture');
select is((select count(*)::integer from public.reportable_pictures('profile', 'teen_17')), 0, 'never the caller''s own');
select is((select count(*)::integer from public.reportable_pictures('profile', 'no_such_person')), 0, 'and nothing for an unknown profile');
reset role;
-- Link cards draw titles and colours only, so no card keeps a copy of a removed picture.
select is((select count(*)::integer from pg_proc join pg_namespace on pg_namespace.oid = pronamespace
           where nspname = 'public' and proname like 'link\_card\_%\_details'
             and prosrc ~ '(picture_checks|cover_tall_path|cover_square_path|avatar_picture|banner_picture|logo_picture)'), 0,
  'no link card draws an uploaded picture');

select * from finish();
rollback;
