-- Database tests for staff access and the staff log (story S1-E2-25, STAFF-RULES-1).
-- What it proves (allowed and denied):
-- - a staff account takes only the company Google login; with the switch staff_company_login_only
--   on, another outside login on the account closes the staff area, and without one it stays open;
-- - a session that was ended or is too old holds no staff powers; an open one does;
-- - a proof of age and a Teacher badge proof open only for the staff member who logged the
--   opening, that one file, for five minutes; a decision taken later logs it again first;
-- - only the owner acts on a staff account (built-in role, custom role or staff address);
-- - nobody signed in writes to the staff log directly;
-- - an owner with the company sign-in does everything as before.
-- Personas: adult_writer (…01), failed_check (…06), teacher (…07), owner (…08), admin (…09),
-- moderator (…10), editor (…12).
-- Test data: made here; rolled back. example.com is a test domain, never the real one.
begin;

create extension if not exists pgtap with schema extensions;

select plan(43);

create temporary table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000006'::uuid as failed_check,
  '00000000-0000-4000-8000-000000000007'::uuid as teacher,
  '00000000-0000-4000-8000-000000000008'::uuid as owner,
  '00000000-0000-4000-8000-000000000009'::uuid as admin,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator,
  '00000000-0000-4000-8000-000000000012'::uuid as editor;
grant select on ids to authenticated;

-- A session as Supabase Auth keeps it: a row in auth.sessions, named in the token.
create function pg_temp.sign_in(persona_id uuid, method text, started timestamptz default now())
returns uuid language plpgsql as $$
declare
  new_session_id uuid := gen_random_uuid();
begin
  perform set_config('role', 'postgres', true);
  insert into auth.sessions (id, user_id, created_at, updated_at) values (new_session_id, persona_id, started, started);
  perform set_config('request.jwt.claims', json_build_object(
    'sub', persona_id, 'role', 'authenticated', 'session_id', new_session_id,
    'amr', json_build_array(json_build_object('method', method, 'timestamp', extract(epoch from started)::bigint))
  )::text, true);
  perform set_config('role', 'authenticated', true);
  return new_session_id;
end;
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- Connects a login from Settings; a Workspace domain makes it a Workspace account.
create function pg_temp.connect(persona_id uuid, provider_name text, login_email text, workspace_domain text)
returns void language plpgsql as $$
begin
  insert into public.identity_link_requests (user_id, provider) values (persona_id, provider_name);
  insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
  values (provider_name || '-' || login_email, persona_id,
    jsonb_strip_nulls(jsonb_build_object('sub', provider_name || '-' || login_email, 'email', login_email,
      'email_verified', true, 'custom_claims', case when workspace_domain is null then null
        else jsonb_build_object('hd', workspace_domain) end)),
    provider_name, now(), now());
end;
$$;
-- The hint a refused statement gives, or "no error".
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  given_hint text;
begin
  execute statement;
  return 'no error';
exception when others then
  get stacked diagnostics given_hint = pg_exception_hint;
  return given_hint;
end;
$$;

/* ---------- 1. The session ---------- */

delete from vault.secrets where name = 'staff_email_domain';
create temporary table opened as select pg_temp.sign_in((select admin from ids), 'password') as session_id;
select ok(public.is_staff_session(), 'an open session holds staff powers');
select pg_temp.as_owner();
delete from auth.sessions where id = (select session_id from opened);
select set_config('request.jwt.claims', json_build_object('sub', (select admin from ids), 'role', 'authenticated',
  'session_id', (select session_id from opened))::text, true), set_config('role', 'authenticated', true);
select ok(not public.is_staff_session(), 'a session that was ended holds none, even while its token lasts');
select ok(not public.staff_may('settings', 'view'), 'and staff_may() refuses it');
select ok(public.my_staff_session_ended(), 'and the staff area asks for a new sign-in');
select pg_temp.sign_in((select admin from ids), 'password', now() - interval '13 hours');
select ok(not public.is_staff_session(), 'a session older than 12 hours holds none, as before');
select pg_temp.as_owner();

/* ---------- 2. The company login ---------- */

-- Discord was connected to the admin's account before the staff domain was set.
select pg_temp.connect((select admin from ids), 'discord', 'admin@elsewhere.example', null);
select vault.create_secret('example.com', 'staff_email_domain');
select pg_temp.connect((select admin from ids), 'google', 'admin@example.com', 'example.com');
select pg_temp.connect((select owner from ids), 'google', 'owner@example.com', 'example.com');
select pg_temp.connect((select moderator from ids), 'google', 'moderator@example.com', 'example.com');

select throws_like($$ select pg_temp.connect((select owner from ids), 'discord', 'owner@elsewhere.example', null) $$,
  'staff_login_only%', 'a staff account can''t connect another provider');
select throws_like($$ select pg_temp.connect((select owner from ids), 'google', 'owner@elsewhere.example', null) $$,
  'staff_login_only%', 'nor a Google account outside the staff domain');
select lives_ok($$ select pg_temp.connect((select adult_writer from ids), 'discord', 'writer@elsewhere.example', null) $$,
  'a member still connects any provider');

select is((select is_enabled from public.feature_flags where key = 'staff_company_login_only'), false,
  'the stricter sign-in check starts switched off');
select pg_temp.sign_in((select admin from ids), 'oauth');
select ok(public.is_staff_session(), 'while it is off, a provider sign-in on an account with the company login counts, as before');
select pg_temp.sign_in((select adult_writer from ids), 'oauth');
select is((select count(*)::integer from public.feature_flags where key = 'staff_company_login_only'), 0,
  'a member can''t see the switch');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'staff_company_login_only';
select pg_temp.sign_in((select admin from ids), 'oauth');
select ok(not public.is_staff_session(), 'once it is on, an account with another outside login gets no staff powers');
select pg_temp.as_owner();
delete from auth.identities where user_id = (select admin from ids) and provider = 'discord';
select pg_temp.sign_in((select admin from ids), 'oauth');
select ok(public.is_staff_session(), 'and gets them back once that login is disconnected');
select pg_temp.sign_in((select admin from ids), 'password');
select ok(not public.is_staff_session(), 'a password session never counts');

/* ---------- 2b. Disconnecting a login ---------- */

select pg_temp.as_owner();
delete from auth.sessions;
select pg_temp.connect((select moderator from ids), 'google', 'second@example.com', 'example.com');
select pg_temp.sign_in((select moderator from ids), 'oauth');
select pg_temp.sign_in((select adult_writer from ids), 'oauth');
select pg_temp.as_owner();
delete from auth.identities where user_id = (select adult_writer from ids) and provider = 'discord';
select is((select count(*) from auth.sessions where user_id = (select adult_writer from ids)), 1::bigint,
  'a member who disconnects a login keeps their sessions');
delete from auth.identities where user_id = (select moderator from ids) and provider = 'email';
select is((select count(*) from auth.sessions where user_id = (select moderator from ids)), 1::bigint,
  'an email login is not an outside login, so nothing ends');
delete from auth.identities where user_id = (select moderator from ids) and provider_id = 'google-second@example.com';
select is((select count(*) from auth.sessions where user_id = (select moderator from ids)), 0::bigint,
  'a staff account that disconnects an outside login is signed out everywhere');
select ok(not has_function_privilege('authenticated', 'public.end_sessions_after_disconnect()', 'execute'),
  'and nobody calls that step from the app');

/* ---------- 3. Private documents ---------- */

select pg_temp.as_owner();
select public.open_age_proof_ticket((select failed_check from ids));
insert into storage.objects (bucket_id, name) values
  ('age-proofs', '11111111-1111-4111-8111-111111111111.jpg'),
  ('age-proofs', '22222222-2222-4222-8222-222222222222.jpg'),
  ('teacher-proofs', '33333333-3333-4333-8333-333333333333.pdf');
create temporary table proofs as
with added as (
  insert into public.age_proof_files (user_id, manual_age_check_id, object_name, role, document_kind)
  select checks.user_id, checks.id, files.object_name, files.role, files.document_kind
  from public.manual_age_checks as checks
  cross join (values
    ('11111111-1111-4111-8111-111111111111.jpg', 'guardian_id', null),
    ('22222222-2222-4222-8222-222222222222.jpg', 'birth_certificate', null)) as files(object_name, role, document_kind)
  where checks.user_id = (select failed_check from ids) and checks.status = 'open'
  returning id, object_name)
select * from added;
insert into public.teacher_checks (user_id, way, status, proof_path)
values ((select adult_writer from ids), 'proof', 'waiting_for_staff', '33333333-3333-4333-8333-333333333333.pdf');
create temporary table checks as
select id from public.teacher_checks where proof_path = '33333333-3333-4333-8333-333333333333.pdf';
grant select on proofs, checks to authenticated;

select pg_temp.sign_in((select owner from ids), 'oauth');
select is((select count(*)::integer from storage.objects where bucket_id in ('age-proofs', 'teacher-proofs')), 0,
  'denied: age_proofs_select_staff, teacher_proofs_select_staff: no document opens before the log holds it');
select is(public.admin_open_age_proof((select id from proofs where object_name like '1111%')),
  '11111111-1111-4111-8111-111111111111.jpg', 'the owner logs opening one proof of age');
select is((select string_agg(name, ',') from storage.objects where bucket_id = 'age-proofs'),
  '11111111-1111-4111-8111-111111111111.jpg', 'allowed: age_proofs_select_staff: that file opens, and only that one');
select is(public.admin_open_teacher_proof((select id from checks)), '33333333-3333-4333-8333-333333333333.pdf',
  'the owner logs opening a teacher''s proof');
select is((select count(*)::integer from storage.objects where bucket_id = 'teacher-proofs'), 1,
  'allowed: teacher_proofs_select_staff: that file opens');

select pg_temp.sign_in((select admin from ids), 'oauth');
select is((select count(*)::integer from storage.objects where bucket_id in ('age-proofs', 'teacher-proofs')), 0,
  'denied: a colleague''s entry in the log opens nothing for the admin');

-- Six minutes later. The log can't be changed, so its entries are written again with an older time.
select pg_temp.as_owner();
set local session_replication_role = replica;
update public.audit_log set created_at = now() - interval '6 minutes'
where action in ('sensitive_read.age_proof_opened', 'sensitive_read.teacher_proof_opened')
  and target_id in (select id::text from proofs union all select id::text from checks);
set local session_replication_role = origin;
select pg_temp.sign_in((select owner from ids), 'oauth');
select is((select count(*)::integer from storage.objects where bucket_id in ('age-proofs', 'teacher-proofs')), 0,
  'denied: after five minutes nothing opens any more');
select set_config('storage.allow_delete_query', 'true', true);
delete from storage.objects where bucket_id = 'teacher-proofs';
select throws_ok($$ select public.admin_decide_teacher_check((select id from checks), 'approved', 'Staff card checked.') $$,
  '23514', 'Delete the proof first.', 'nor can the file be deleted without a new entry in the log');
select public.admin_open_teacher_proof((select id from checks));
delete from storage.objects where bucket_id = 'teacher-proofs';
select is(public.admin_decide_teacher_check((select id from checks), 'approved', 'Staff card checked.') ->> 'outcome', 'ok',
  'a decision after the time has run out: logged again, deleted, saved');

/* ---------- 4. Staff accounts ---------- */

-- teacher (…07) holds a custom role.
select pg_temp.as_owner();
insert into public.staff_custom_roles (name, user_id) values ('Staff rules test', (select owner from ids));
insert into public.staff_custom_role_holders (custom_role_id, user_id, granted_by_user_id)
select id, (select teacher from ids), (select owner from ids) from public.staff_custom_roles where name = 'Staff rules test';

select pg_temp.sign_in((select moderator from ids), 'oauth');
select is(pg_temp.hint_of($$ select public.admin_sign_out_everywhere((select owner from ids), 'Try') $$), 'staff_account',
  'a moderator can''t sign the owner out');
select is(pg_temp.hint_of($$ select public.admin_set_member_detail((select admin from ids), 'bio', 'Hello', 'Try') $$), 'staff_account',
  'nor change an admin''s details');
select is(pg_temp.hint_of($$ select public.admin_reset_pen_name((select teacher from ids), 'Try') $$), 'staff_account',
  'nor reset the pen name of someone with a custom role');
select is(pg_temp.hint_of($$ select public.admin_set_birth_date((select editor from ids), '1990-01-01', 'Try') $$), 'staff_account',
  'nor correct a colleague''s date of birth');
select is(pg_temp.hint_of($$ select public.admin_set_birthday((select editor from ids), 'Try') $$), 'staff_account',
  'nor their birthday');
select is(pg_temp.hint_of($$ select public.admin_apply_sanction((select teacher from ids), 'warning', null, null, 'Try', 'Try') $$),
  'staff_account', 'nor sanction someone with a custom role');
select is(pg_temp.hint_of($$ select public.admin_sign_out_everywhere((select adult_writer from ids), 'Lost phone') $$), 'no error',
  'allowed: a moderator still acts on a member''s account');
select pg_temp.sign_in((select admin from ids), 'oauth');
select is(pg_temp.hint_of($$ select public.admin_sign_out_everywhere((select moderator from ids), 'Try') $$), 'staff_account',
  'an admin can''t act on a staff account either');

/* ---------- 5. The staff log ---------- */

select throws_ok($$ select public.log_staff_action('test.action', 'profiles') $$, '42501',
  'permission denied for function log_staff_action', 'staff can''t write an entry of their own');
select throws_ok($$ select public.log_sensitive_read('draft_opened', 'chapters') $$, '42501',
  'permission denied for function log_sensitive_read', 'nor an entry about a private item');

/* ---------- 6. The owner, as before ---------- */

select pg_temp.sign_in((select owner from ids), 'oauth');
select is(public.my_staff_sign_in() ->> 'needs_workspace', 'false', 'the owner''s company sign-in is enough');
select ok(public.staff_may('settings', 'act') and public.staff_may('roles', 'act') and public.staff_may('open_market', 'act'),
  'the owner reaches every area');
select is(pg_temp.hint_of($$ select public.admin_sign_out_everywhere((select moderator from ids), 'Lost laptop') $$), 'no error',
  'the owner signs a staff account out');
select is(pg_temp.hint_of($$ select public.admin_apply_sanction((select teacher from ids), 'warning', null, null, 'Checked', 'A warning') $$),
  'no error', 'and warns an account with a custom role');
select throws_ok($$ select public.admin_apply_sanction((select admin from ids), 'warning', null, null, 'Checked', 'A warning') $$,
  '23514', null, 'an account with a built-in role still loses the role first');
select ok((select count(*) from public.audit_log where user_id = (select owner from ids) and created_at = now()) >= 4,
  'and every step of the owner is in the staff log');

select * from finish();
rollback;
