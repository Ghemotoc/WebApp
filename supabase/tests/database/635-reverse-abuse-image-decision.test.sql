-- Database tests for reversing a decision about a suspected sexual image of a child
-- (S1-E10-29; Laura, LEGAL, and Nora, SAFETY, 23 Dec 2026; GDPR art. 5(1)(d) and (e), 17(1) and 19).
-- What it proves:
-- - while a record stands, the picture, the ban and the appeal can't be changed in the usual places, and
--   the answer names the case, but only to safeguarding staff;
-- - "not a sexual image of a child" deletes the record, its addresses and the fingerprint, opens the
--   account and shows the picture only when its file still exists;
-- - "someone else uploaded it" keeps the record, marked, opens the account and leaves the picture removed;
-- - another standing record keeps the account closed, and reversing the last one opens it;
-- - the first decider asks and another person confirms; alone, the first decider confirms and the log says so;
-- - "someone else uploaded it" waits for the police report and for the end of a request to wait, checked
--   again at the confirmation (Nora, 23 Dec 2026);
-- - a police request keeps the record until the hold is lifted;
-- - the member gets one answer that never mentions the police, and an open appeal is accepted with it;
-- - staff see that the police must be told until they write the day;
-- - the staff log holds no address, fingerprint, description or typed reason;
-- - only safeguarding staff can do any of it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(69);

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
-- The detail a statement raises: the case the page links to.
create function pg_temp.problem_case(statement text) returns text language plpgsql as $$
declare
  found_detail text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_detail = pg_exception_detail;
  return found_detail;
end;
$$;
create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from named where label = wanted $$;
-- A payload as server/abuse-image.ts makes it, and its signature with the test secret.
create function pg_temp.payload(picture uuid) returns text language sql as $$
  select jsonb_build_object('purpose', 'abuse_image', 'pictureId', picture, 'fileSha256', repeat('c', 64),
    'issuedAt', extract(epoch from now())::bigint)::text;
$$;
-- Presses "Sexual image of a minor" on a picture's case, as the server does.
create function pg_temp.press(wanted text) returns jsonb language sql as $$
  select public.admin_reject_abuse_image(pg_temp.id_of('c' || wanted), 'WORDS FOR THE POLICE', 'We removed it.',
    'We closed your account.', 'Clear case.', pg_temp.payload(pg_temp.id_of('p' || wanted)),
    encode(extensions.hmac(pg_temp.payload(pg_temp.id_of('p' || wanted)), 'test-signup-secret', 'sha256'), 'hex'));
$$;
create function pg_temp.reverse(wanted text, outcome text) returns text language sql as $$
  select public.admin_reverse_abuse_image_decision(pg_temp.id_of('c' || wanted), outcome, 'TYPED REASON');
$$;
create function pg_temp.page(wanted text) returns jsonb language sql as $$
  select public.admin_abuse_image_reversal(pg_temp.id_of('c' || wanted));
$$;
-- The three below read past row-level security.
create function pg_temp.record_of(wanted text) returns uuid language sql security definer as $$
  select id from public.abuse_image_evidence where case_id = (select id from named where label = 'c' || wanted);
$$;
create function pg_temp.is_banned(persona text) returns boolean language sql security definer as $$
  select (public.active_sanction(('00000000-0000-4000-8000-0000000000' || persona)::uuid, 'ban')).id is not null;
$$;
create function pg_temp.status_of(wanted text) returns text language sql security definer as $$
  select status::text || case when public.is_moderated_away('picture', id) then ', removed' else ', shown' end
  from public.picture_checks where id = (select id from named where label = 'p' || wanted);
$$;
-- The last message from the team to a member.
create function pg_temp.last_mail(persona text) returns text language sql security definer as $$
  select messages.body from public.moderator_mail_messages as messages
  join public.moderator_mail_threads as threads on threads.id = messages.thread_id
  where threads.user_id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid and messages.from_team
  order by messages.created_at desc, threads.reference desc limit 1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';
update public.feature_flags set is_enabled = true where key in ('picture_uploads', 'abuse_image_addresses');
update public.feature_flags set is_enabled = false where key = 'picture_check';
update public.profiles set locale = 'en' where handle_slug is not null
  and id::text like '00000000-0000-4000-8000-0000000000%';

-- One picture each: 1 adult_writer, 2 and 3 blocker (two cases), 4 blocked, 5 teen_17, 6 failed_check
-- (a match by the picture check that nobody decided yet).
insert into public.picture_checks (user_id, bucket, path, kind, uploader_ip_scrambled, uploader_ip_period)
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid, 'avatars', 'r635/' || n || '.png', 'avatar',
    repeat('e', 64), '2026-12'
  from (values (1, '01'), (2, '15'), (3, '15'), (4, '16'), (5, '02'), (6, '06')) as pictures (n, persona);
insert into named select 'p' || substr(path, 6, 1), id from public.picture_checks where path like 'r635/%';
-- The files of 1 and 4 still exist: the nightly sweep hasn't run yet.
insert into storage.objects (bucket_id, name) values ('avatars', 'r635/1.png'), ('avatars', 'r635/4.png');
select pg_temp.sign_in('03');
select public.report_item('picture', id::text, 'child_sexual_content') from named where label like 'p%';
reset role;
insert into named select 'c' || substr(label, 2, 1), cases.id from named
  join public.cases on cases.item_type = 'picture' and cases.item_id = named.id where label like 'p%';
insert into auth.sessions (id, user_id, created_at, updated_at, ip)
  select gen_random_uuid(), user_id, now(), now(), '203.0.113.7'::inet
  from public.picture_checks where path like 'r635/%';

select pg_temp.sign_in('10');
select pg_temp.press(n) from (values ('1'), ('2'), ('3'), ('4'), ('5')) as cases (n);
reset role;
select public.record_abuse_image_evidence(picture_checks, cases, 'known_image_match', 'A match.', null)
  from public.picture_checks, public.cases
  where picture_checks.path = 'r635/6.png' and cases.id = pg_temp.id_of('c6');

/* ---------- 1. Nowhere else ---------- */

select pg_temp.sign_in('10');
select is(pg_temp.problem($$select public.admin_restore_item((select id from public.moderated_items
    where item_id = pg_temp.id_of('p1') and restored_at is null), 'Restore.')$$),
  '23514:abuse_image_reversal_needed', 'the picture is not restored in the usual place');
select is(pg_temp.problem($$select public.admin_lift_sanction((select id from public.sanctions
    where case_id = pg_temp.id_of('c1') and kind = 'ban'), 'Lift.')$$),
  '23514:abuse_image_reversal_needed', 'the ban is not lifted there either');
select is(pg_temp.problem_case($$select public.admin_lift_sanction((select id from public.sanctions
    where case_id = pg_temp.id_of('c2') and kind = 'ban'), 'Lift.')$$), pg_temp.id_of('c2')::text,
  'and the answer names the case to go to');
select pg_temp.sign_in('09');
select is(pg_temp.problem($$select public.admin_lift_sanction((select id from public.sanctions
    where case_id = pg_temp.id_of('c2') and kind = 'ban'), 'Lift.')$$), '23514:other_staff_decide',
  'staff without the safeguarding permission read only that others decide');
select is(pg_temp.problem_case($$select public.admin_lift_sanction((select id from public.sanctions
    where case_id = pg_temp.id_of('c2') and kind = 'ban'), 'Lift.')$$), '', 'and the answer names no case');
reset role;
-- As the picture check leaves a match: held, until someone decides.
update public.picture_checks set status = 'held' where path = 'r635/6.png';
select is(pg_temp.problem($$update public.picture_checks set status = 'approved' where path = 'r635/6.png'$$),
  '23514:other_staff_decide', 'a matched picture is not approved without a reversal');
insert into public.statements_of_reasons (reference, user_id, case_id, action, ground, ground_key, language, appeal_until)
  values ('S-635001', '00000000-0000-4000-8000-000000000016', pg_temp.id_of('c4'), 'ban', 'law', 'child_safety', 'en',
    now() + interval '6 months');
insert into public.appeals (reference, user_id, statement_id, explanation)
  values ('A-635001', '00000000-0000-4000-8000-000000000016',
    (select id from public.statements_of_reasons where reference = 'S-635001'), 'It was not me.');
select pg_temp.sign_in('08');
select is(pg_temp.problem($$select public.admin_decide_appeal((select id from public.appeals
    where reference = 'A-635001'), 'overturned', 'Note.', 'Message.')$$),
  '23514:abuse_image_reversal_needed', 'an appeal about it is accepted only through the reversal');

/* ---------- 2. Who may, and what it asks ---------- */

select pg_temp.sign_in('09');
select is(pg_temp.problem($$select pg_temp.reverse('1', 'not_abuse_image')$$), '42501:',
  'denied: staff without the safeguarding permission can''t reverse');
select is(pg_temp.problem($$select pg_temp.page('1')$$), '42501:', 'denied: nor see the state');
select is(pg_temp.problem($$select * from public.admin_open_abuse_image_reversals()$$), '42501:', 'denied: nor what waits');
select pg_temp.sign_in('01');
select is(pg_temp.problem($$select public.admin_confirm_abuse_image_reversal(pg_temp.id_of('c1'))$$), '42501:',
  'denied: a member can''t confirm');
select pg_temp.sign_in('08');
select is(pg_temp.problem($$select pg_temp.reverse('1', null)$$), '23514:', 'a reversal says what was wrong');
select is(pg_temp.problem($$select public.admin_reverse_abuse_image_decision(pg_temp.id_of('c1'), 'not_abuse_image', ' ')$$),
  '23514:', 'and why');
select is(pg_temp.page('1') ->> 'state', 'standing', 'the case page says that the decision stands');

/* ---------- 3. The first decider asks, another person confirms ---------- */

select pg_temp.sign_in('10');
select is(pg_temp.page('1') ->> 'needsOtherPerson', 'true', 'the first decider reads that someone else confirms');
select is(pg_temp.reverse('1', 'not_abuse_image'), 'waiting', 'so the reversal waits');
select is(pg_temp.is_banned('01'), true, 'and nothing has changed yet');
select is(pg_temp.problem($$select public.admin_confirm_abuse_image_reversal(pg_temp.id_of('c1'))$$),
  '42501:other_person_confirms', 'denied: who asked can''t confirm while someone else can');
select is(pg_temp.problem($$select pg_temp.reverse('1', 'not_abuse_image')$$), '23514:', 'nor ask twice');
select is((select task from public.admin_open_abuse_image_reversals()), 'wait', 'Today says it waits for another person');
select is(public.admin_withdraw_abuse_image_reversal(pg_temp.id_of('c1')), true, 'the request can be withdrawn');
select is(pg_temp.page('1') ->> 'state', 'standing', 'and the decision stands again');
select pg_temp.reverse('1', 'not_abuse_image');
select pg_temp.sign_in('08');
select results_eq($$ select case_id, task from public.admin_open_abuse_image_reversals() $$,
  $$ values (pg_temp.id_of('c1'), 'confirm') $$,
  'the other person sees it on Today');
-- The table itself, through row-level security.
select is((select count(*)::integer from public.abuse_image_reversals), 1,
  'allowed: abuse_image_reversals_select_safeguarding: safeguarding staff read the reversal');
select pg_temp.sign_in('09');
select is((select count(*)::integer from public.abuse_image_reversals), 0,
  'denied: abuse_image_reversals_select_safeguarding: an admin without the permission reads none');
select pg_temp.sign_in('08');
select is(pg_temp.page('1') ->> 'mayConfirm', 'true', 'and may confirm it');

/* ---------- 4. Not a sexual image of a child ---------- */

select is(public.admin_confirm_abuse_image_reversal(pg_temp.id_of('c1')), true, 'the other person confirms');
select is(pg_temp.record_of('1'), null, 'the record is gone');
select is(pg_temp.is_banned('01'), false, 'the ban is lifted');
select is(pg_temp.status_of('1'), 'approved, shown', 'the picture shows again, because its file still existed');
select is(pg_temp.page('1') - 'reason' @> '{"state": "done", "pictureReturned": true, "accountOpened": true,
  "confirmedAlone": false, "keptForPolice": false, "policeToTell": false}'::jsonb, true, 'the case page says what happened');
select is(pg_temp.last_mail('01') like '%not a sexual image of a child%shows again%works again%', true,
  'the member reads that it was wrong and what works again');
reset role;
select results_eq($$ select file_sha256, uploader_ip_scrambled, uploader_ip_period from public.picture_checks where path = 'r635/1.png' $$,
  $$ values (null::text, null::text, null::text) $$, 'the fingerprint and the upload address are gone');
select is((select count(*)::integer from public.storage_files_to_sweep(1000) where name = 'r635/1.png'), 0,
  'the nightly sweep leaves its file alone');
select is((select banned_until from auth.users where id = '00000000-0000-4000-8000-000000000001'), null, 'sign-in works');
select is((select count(*)::integer from public.abuse_image_notices where case_id = pg_temp.id_of('c1') and sent_at is null), 0,
  'the notice about the first decision never leaves');

/* ---------- 5. Another record about the same person ---------- */

select pg_temp.sign_in('08');
select is(jsonb_array_length(pg_temp.page('2') -> 'otherCases'), 1, 'the page warns about the other case');
select is(pg_temp.reverse('2', 'not_abuse_image'), 'done', 'someone who did not decide it needs no confirmation');
select is(pg_temp.is_banned('15'), true, 'the account stays closed while the other record stands');
select is(pg_temp.last_mail('15') like '%already deleted%stays closed because of another decision%', true,
  'the member reads that the picture can''t come back and why the account stays closed');
select is(pg_temp.status_of('2'), 'removed, removed', 'a picture without its file stays removed');
select pg_temp.reverse('3', 'not_abuse_image');
select is(pg_temp.is_banned('15'), false, 'reversing the last one opens the account');

/* ---------- 6. Someone else uploaded it: the police first, then the answer to an open appeal ---------- */

select is(pg_temp.page('4') @> '{"reportedToPolice": false, "policeWaitUntil": null}'::jsonb, true,
  'the page says that the police have no report yet');
select is(pg_temp.problem($$select pg_temp.reverse('4', 'other_uploader')$$), '23514:police_first',
  'without a police report it is refused, because the uploader may still read the account');
select is(pg_temp.is_banned('16') and pg_temp.page('4') ->> 'state' = 'standing', true, 'and nothing changed');
reset role;
insert into public.safeguarding_referrals (user_id, case_id, authority_name, is_police_report)
  values ('00000000-0000-4000-8000-000000000010', pg_temp.id_of('c4'), 'Police', true);
select pg_temp.sign_in('10');
select public.admin_hold_abuse_image_notice(pg_temp.id_of('c4'), 'Police, Iași', 'K-4', current_date + 7);
select is(pg_temp.problem($$select pg_temp.reverse('4', 'other_uploader')$$), '23514:police_first',
  'nor while the police ask us to wait');
select is(pg_temp.page('4') ->> 'policeWaitUntil', (current_date + 7)::text, 'and the page gives the day');
select public.admin_hold_abuse_image_notice(pg_temp.id_of('c4'), null, null, null);
select is(pg_temp.reverse('4', 'other_uploader'), 'waiting', 'after that, the first decider can ask');
-- The report is taken away while the request waits, so the check at the confirmation shows.
reset role;
update public.safeguarding_referrals set is_police_report = false where case_id = pg_temp.id_of('c4');
select pg_temp.sign_in('08');
select is(pg_temp.problem($$select public.admin_confirm_abuse_image_reversal(pg_temp.id_of('c4'))$$),
  '23514:police_first', 'and it is checked again when the other person confirms');
reset role;
update public.safeguarding_referrals set is_police_report = true where case_id = pg_temp.id_of('c4');
select pg_temp.sign_in('08');
select is(public.admin_confirm_abuse_image_reversal(pg_temp.id_of('c4')), true, 'with the report, the other reason');
select is(pg_temp.record_of('4') is not null, true, 'keeps the record');
select is(public.admin_abuse_image_evidence(pg_temp.id_of('c4')) ->> 'reversalOutcome', 'other_uploader', 'marked');
select is(public.admin_build_evidence_pack(pg_temp.id_of('c4'), 'For the police.')
  #>> '{item,content,abuse_image_evidence,reversal_note}', 'The account holder did not upload it.', 'also in the evidence pack');
select is(pg_temp.is_banned('16'), false, 'the account opens');
select is(pg_temp.status_of('4'), 'removed, removed', 'the picture stays removed');
reset role;
select is((select count(*)::integer from public.storage_files_to_sweep(1000) where name = 'r635/4.png'), 1,
  'and its file still goes');
select is((select status::text || ' ' || (message_to_person like '%someone else%old password no longer works%')::text
           from public.appeals where reference = 'A-635001'), 'overturned true', 'the open appeal is accepted with the answer');
select is((select message_to_person ~* 'police' from public.appeals where reference = 'A-635001'), false,
  'which doesn''t mention the police');
select pg_temp.sign_in('08');
select is((select task from public.admin_open_abuse_image_reversals()), 'police', 'Today says to tell the police');
select is(pg_temp.problem($$select public.admin_log_reversal_told_police(pg_temp.id_of('c4'), current_date + 2)$$),
  '23514:police_told_day_wrong', 'on a day that has come');
select public.admin_log_reversal_told_police(pg_temp.id_of('c4'), (now() at time zone 'Europe/Bucharest')::date);
select is((select count(*)::integer from public.admin_open_abuse_image_reversals()), 0, 'and stops once the day is written');

/* ---------- 7. A police request, and one person alone ---------- */

select public.admin_set_evidence_hold(pg_temp.record_of('5'), true, 'Asked.', current_date, 'Police, Cluj', 'K-1');
reset role;
delete from public.staff_permissions where permission = 'safeguarding' and user_id = '00000000-0000-4000-8000-000000000008';
select pg_temp.sign_in('10');
select public.admin_hold_abuse_image_notice(pg_temp.id_of('c5'), 'Police, Cluj', 'K-1', current_date + 7);
select is(pg_temp.reverse('5', 'not_abuse_image'), 'done',
  'with nobody else, the first decider reverses alone, and a picture that was fine never waits for the police');
select is(pg_temp.page('5') -> 'policeWaited',
  jsonb_build_object('until', current_date + 7, 'name', 'Police, Cluj', 'reference', 'K-1'),
  'their request to wait is kept with the reversal');
select is(pg_temp.page('5') ->> 'policeToTell', 'true', 'and they are told of the change, because they know the case');
select is(pg_temp.page('5') @> '{"confirmedAlone": true, "keptForPolice": true}'::jsonb, true,
  'the page says so, and that the police request keeps the record');
select public.admin_set_evidence_hold(pg_temp.record_of('5'), false, 'The police are done.');
select is(pg_temp.record_of('5'), null, 'lifting the hold deletes it');

/* ---------- 8. A match that nobody decided yet, and the log ---------- */

select is(pg_temp.reverse('6', 'not_abuse_image') || ' ' || (pg_temp.page('6') -> 'accountOpened')::text, 'done null',
  'a match is reversed in the same step, and an account that was open needs no opening');
reset role;
select is((select status || ' ' || decision from public.cases where id = pg_temp.id_of('c6')), 'decided no_action',
  'its case is decided with it');
select is((select count(*)::integer from public.audit_log where to_jsonb(audit_log)::text
    ~ '203\.0\.113|eeeeeeee|cccccccc|WORDS FOR THE POLICE|TYPED REASON'), 0,
  'the log holds no address, fingerprint, description or typed reason');

select * from finish();
rollback;
