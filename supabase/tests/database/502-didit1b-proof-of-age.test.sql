-- Database tests for proof of age (DIDIT-1b; Robert, 11 Dec 2026; CLAUDE.md rules 1, 5, 12, 15).
-- What it proves:
-- - only a member whose age check needs proof can add a file, under a random name; the member
--   can't read it back; only staff who handle accounts read or delete it (policies
--   age_proofs_insert_own, age_proofs_select_staff, age_proofs_delete_staff: allowed and denied);
-- - submit_age_proof() needs a known kind and the member's own file, and a second file replaces
--   the first;
-- - the parent or guardian route: our server's signature, never the account's own email, no
--   second email within a minute; the link shows only the username; the two files are the ones
--   the link was given; the tick is needed; a link works once; "Not for me" leaves a note;
-- - staff see the proof on the record page, each view is logged, a decision is refused while a
--   file is still in Storage, then keeps only the result, the method and when the file went, and
--   answers and closes the ticket;
-- - the nightly job forgets files older than 30 days and the sweep then lists them;
-- - policies age_proof_files_select_own and age_proof_guardian_links_select_own: allowed and denied.
begin;

create extension if not exists pgtap with schema extensions;

select plan(47);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- A payload as server/age-check-guardian.ts signs it, with the test secret below.
create function pg_temp.signed(payload text) returns text language sql as $$
  select encode(extensions.hmac(payload, 'test-age-secret', 'sha256'), 'hex');
$$;
create function pg_temp.hash(token text) returns text language sql as $$
  select encode(extensions.digest(token, 'sha256'), 'hex');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-age-secret', 'age_check_secret')
  where not exists (select 1 from vault.secrets where name = 'age_check_secret');
select vault.update_secret(id, 'test-age-secret') from vault.secrets where name = 'age_check_secret';

-- failed_check (…06) failed its age check; a face mismatch opened a manual check and a ticket
-- (as DIDIT-1a's open_age_proof_ticket() does). adult_writer (…01) needs no proof. moderator
-- (…10) handles accounts; support (…11) only views them.
select public.open_age_proof_ticket('00000000-0000-4000-8000-000000000006');

/* ---------- 1. Who may add a file ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner_id)
     values ('age-proofs', '11111111-1111-4111-8111-111111111111.jpg', auth.uid()::text) $$,
  '42501', null, 'denied: age_proofs_insert_own: a member whose age needs no proof can''t add a file');
select is(public.my_age_check() #>> '{proof,can_send}', 'false', 'and their page says no proof is needed');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select is(public.my_age_check() #>> '{proof,can_send}', 'true', 'the member whose face didn''t match may send proof');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner_id)
     values ('age-proofs', '00000000-0000-4000-8000-000000000006.jpg', auth.uid()::text) $$,
  '42501', null, 'denied: age_proofs_insert_own: a file can''t be named after the user ID');
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner_id)
     values ('age-proofs', '22222222-2222-4222-8222-222222222222.jpg', auth.uid()::text) $$,
  'allowed: age_proofs_insert_own: the member adds a file under a random name');
select is((select count(*)::integer from storage.objects where bucket_id = 'age-proofs'), 0,
  'denied: age_proofs_select_staff: the member can''t read their own file back');

/* ---------- 2. The member's own document ---------- */

select throws_ok($$ select public.submit_age_proof('selfie', '22222222-2222-4222-8222-222222222222.jpg') $$,
  '23514', 'Pick the kind of document.', 'an unknown kind of document is refused');
select throws_ok($$ select public.submit_age_proof('passport', '33333333-3333-4333-8333-333333333333.jpg') $$,
  '23514', 'Upload the file first.', 'a file that isn''t there can''t be sent');
select is(public.submit_age_proof('passport', '22222222-2222-4222-8222-222222222222.jpg') ->> 'outcome', 'ok',
  'the passport goes to the manual age check');
select is(public.my_age_check() #>> '{proof,route}', 'own', 'the page says the member sent their own document');
select is((public.my_age_check() #>> '{proof,delete_by}')::date, (now() + interval '30 days')::date,
  'and that the file goes within 30 days at the latest');
insert into storage.objects (bucket_id, name, owner_id)
values ('age-proofs', '44444444-4444-4444-8444-444444444444.pdf', auth.uid()::text);
select public.submit_age_proof('birth_certificate', '44444444-4444-4444-8444-444444444444.pdf');
select is((select string_agg(object_name || ':' || document_kind, ',') from public.age_proof_files),
  '44444444-4444-4444-8444-444444444444.pdf:birth_certificate',
  'allowed: age_proof_files_select_own: the member reads one row, and a second file replaced the first');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.age_proof_files), 0,
  'denied: age_proof_files_select_own: another member reads none of them');

/* ---------- 3. The parent or guardian route ---------- */

-- The member's own email, read as the owner (reset role first): members can't read auth.users.
reset role;
select set_config('test.own_email',
  (select lower(email) from auth.users where id = '00000000-0000-4000-8000-000000000006'), true);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select throws_ok(
  $$ select public.begin_guardian_age_proof('parent@example.com', 'en', pg_temp.hash('g-1'), 'not-a-signature') $$,
  '42501', null, 'a link our server didn''t sign is refused');
select throws_ok(
  $$ select public.begin_guardian_age_proof(
       current_setting('test.own_email'), 'en', pg_temp.hash('g-own'),
       pg_temp.signed('guardian|' || auth.uid() || '|' || current_setting('test.own_email')
         || '|en|' || pg_temp.hash('g-own'))) $$,
  '23514', 'That''s the email of this account.', 'the account''s own email is refused');
select is(public.begin_guardian_age_proof('Parent@Example.com', 'en', pg_temp.hash('g-1'),
    pg_temp.signed('guardian|00000000-0000-4000-8000-000000000006|parent@example.com|en|' || pg_temp.hash('g-1'))) ->> 'handle',
  'failed_check', 'a signed link is stored and the email names the member''s username');
select throws_ok(
  $$ select public.begin_guardian_age_proof('other@example.com', 'en', pg_temp.hash('g-2'),
       pg_temp.signed('guardian|00000000-0000-4000-8000-000000000006|other@example.com|en|' || pg_temp.hash('g-2'))) $$,
  '23514', 'Wait a minute before sending again.', 'a second email within a minute is refused');
select is(public.my_age_check() #>> '{proof,guardian,email}', 'parent@example.com',
  'the member''s page shows where the link went');
select is((select count(*)::integer from public.age_proof_guardian_links), 1,
  'allowed: age_proof_guardian_links_select_own: the member reads their link');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.age_proof_guardian_links), 0,
  'denied: age_proof_guardian_links_select_own: another member reads none');

select pg_temp.sign_out();
select is(public.guardian_age_proof_request('g-1') - 'expires_at',
  '{"outcome": "ok", "language": "en", "handle": "failed_check", "display_name": "@failed_check"}'::jsonb,
  'the parent or guardian sees only the username, never an email, an ID or a date of birth');
select is(public.guardian_age_proof_request('nobody') ->> 'outcome', 'gone', 'an unknown link shows nothing');
select throws_ok($$ select public.issue_guardian_age_proof_names('g-1', 'pdf', 'jpg') $$,
  '42501', null, 'only the Edge Function hands out file names, never a browser');
select pg_temp.as_owner();
set local role service_role;
select throws_ok($$ select public.issue_guardian_age_proof_names('g-1', 'pdf', 'exe') $$,
  '23514', 'Unknown file ending.', 'an ending that isn''t a picture or a PDF is refused');
select is(public.issue_guardian_age_proof_names('g-1', 'pdf', 'jpg') ->> 'outcome', 'ok',
  'the Edge Function gets two names for a working link');
reset role;
-- The two files arrive through the signed upload addresses (no owner).
insert into storage.objects (bucket_id, name, owner_id)
select 'age-proofs', unnest(issued_names), null from public.age_proof_guardian_links where token_hash = pg_temp.hash('g-1');

select pg_temp.sign_out();
select throws_ok($$ select public.submit_guardian_age_proof('g-1', false) $$,
  '23514', 'Tick that you are the parent or guardian.', 'the tick is needed');
select is(public.submit_guardian_age_proof('g-1', true) ->> 'outcome', 'ok', 'the parent or guardian sends both files');
select is(public.submit_guardian_age_proof('g-1', true) ->> 'outcome', 'used', 'a link works once');
select pg_temp.as_owner();
select is((select string_agg(role, ',' order by role) from public.age_proof_files
  where user_id = '00000000-0000-4000-8000-000000000006'), 'birth_certificate,guardian_id',
  'the check now holds the guardian''s ID and the birth certificate, replacing the member''s own file');
select is((select row(proof_route, guardian_confirmed)::text from public.manual_age_checks
  where user_id = '00000000-0000-4000-8000-000000000006' and status = 'open'), '(guardian,t)',
  'the method is the guardian route, with the tick');

-- A second link that the person says isn't for them.
update public.age_proof_guardian_links set created_at = now() - interval '2 minutes'
  where user_id = '00000000-0000-4000-8000-000000000006';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select public.begin_guardian_age_proof('wrong@example.com', 'ro', pg_temp.hash('g-3'),
  pg_temp.signed('guardian|00000000-0000-4000-8000-000000000006|wrong@example.com|ro|' || pg_temp.hash('g-3')));
select pg_temp.sign_out();
select is(public.decline_guardian_age_proof('g-3') ->> 'outcome', 'ok', '"Not for me" ends the link');
select pg_temp.as_owner();
select is((select count(*)::integer from public.support_ticket_messages
  join public.support_tickets on support_tickets.id = support_ticket_messages.ticket_id
  where support_tickets.requester_user_id = '00000000-0000-4000-8000-000000000006'
    and support_ticket_messages.kind = 'internal_note' and support_ticket_messages.is_automatic), 1,
  'and leaves a note for the team on the age-check ticket');

/* ---------- 4. Staff decide ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is((select count(*)::integer from storage.objects where bucket_id = 'age-proofs'), 0,
  'denied: age_proofs_select_staff: support, who only views accounts, can''t read a proof');
select throws_ok($$ select public.admin_manual_age_checks() $$, '42501', null,
  'support can''t open the manual age checks');
select set_config('storage.allow_delete_query', 'true', true);
delete from storage.objects where bucket_id = 'age-proofs';

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*)::integer from storage.objects where bucket_id = 'age-proofs'), 0,
  'denied: age_proofs_select_staff: a moderator reads no file before its opening is logged');
select is((select has_proof from public.admin_manual_age_checks()
  where handle = 'failed_check'), true, 'the queue says a proof waits');
select is((public.admin_manual_age_check((select request_id from public.admin_manual_age_checks()
  where handle = 'failed_check')) -> 'proof' -> 'files')::text ~ 'object_name', false,
  'the record lists the files without their names');
select is(public.admin_open_age_proof((select (public.admin_manual_age_check(request_id) #>> '{proof,files,0,file_id}')::uuid
  from public.admin_manual_age_checks() where handle = 'failed_check')) ~ '\.(pdf|jpg)$', true,
  'opening a file gives its name for a short view');
select is((select count(*)::integer from storage.objects where bucket_id = 'age-proofs'), 1,
  'denied: age_proofs_delete_staff: support''s delete left the files; allowed: age_proofs_select_staff: the moderator reads the one file they logged');
select throws_ok(
  $$ select public.admin_decide_manual_age_check((select request_id from public.admin_manual_age_checks()
       where handle = 'failed_check'), 'passed_13', 'Birth certificate readable and matches.') $$,
  '23514', 'Delete the proof first.', 'a decision is refused while a file is still in Storage');
select set_config('storage.allow_delete_query', 'true', true);
-- The staff screen deletes each file through Storage, by the name admin_open_age_proof() gives
-- (two steps, as on the site: Storage reads the log as it stands when the delete starts).
create temporary table names as
  select public.admin_open_age_proof((file ->> 'file_id')::uuid) as name
  from jsonb_array_elements(public.admin_manual_age_check((select request_id
    from public.admin_manual_age_checks() where handle = 'failed_check')) #> '{proof,files}') as file;
delete from storage.objects where bucket_id = 'age-proofs' and name in (select names.name from names);
select is(public.admin_decide_manual_age_check((select request_id from public.admin_manual_age_checks()
  where handle = 'failed_check'), 'passed_13', 'Birth certificate readable and matches.') ->> 'result',
  '13_or_over', 'allowed: age_proofs_delete_staff: once the moderator deleted the files, the decision stores 13 or over');

select pg_temp.as_owner();
select is((select row(status, proof_route, proof_deleted_at is not null)::text from public.manual_age_checks
  where user_id = '00000000-0000-4000-8000-000000000006' order by created_at desc limit 1), '(passed_13,guardian,t)',
  'only the result, the method and when the proof went are kept');
select is((select count(*)::integer from public.age_proof_files where user_id = '00000000-0000-4000-8000-000000000006'), 0,
  'the file rows are gone');
select is((select count(*)::integer from public.audit_log
  where action = 'sensitive_read.age_proof_opened' and target_user_id = '00000000-0000-4000-8000-000000000006'), 3,
  'each opening is logged as a sensitive read: the view, then each of the two files to delete it');
select is((select status::text from public.support_tickets
  where requester_user_id = '00000000-0000-4000-8000-000000000006' and 'age-check' = any (tags)), 'solved',
  'the age-check ticket gets the answer and closes');

/* ---------- 5. Nothing stays past 30 days ---------- */

-- A member with a file nobody decided on for 31 days.
select public.open_age_proof_ticket('00000000-0000-4000-8000-000000000005');
insert into storage.objects (bucket_id, name, owner_id, created_at)
values ('age-proofs', '55555555-5555-4555-8555-555555555555.png', '00000000-0000-4000-8000-000000000005',
  now() - interval '31 days');
insert into public.age_proof_files (user_id, manual_age_check_id, object_name, role, document_kind, created_at)
select user_id, id, '55555555-5555-4555-8555-555555555555.png', 'own_document', 'school_card', now() - interval '31 days'
from public.manual_age_checks where user_id = '00000000-0000-4000-8000-000000000005' and status = 'open';
update public.manual_age_checks set proof_route = 'own', proof_sent_at = now() - interval '31 days'
where user_id = '00000000-0000-4000-8000-000000000005' and status = 'open';
select is(public.purge_old_age_proofs(), 1, 'the nightly job forgets the file after 30 days');
select ok(exists (select 1 from public.storage_files_to_sweep(1000)
  where bucket_id = 'age-proofs' and name = '55555555-5555-4555-8555-555555555555.png'),
  'and the storage sweep lists the file for deletion');

select * from finish();
rollback;
