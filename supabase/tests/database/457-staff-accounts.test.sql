-- Database tests for staff accounts on the staff domain (story S1-E2-07c; Robert, 1 Dec 2026).
-- What it proves (allowed and denied):
-- - is_staff_email() knows the staff domain, and nothing is staff while no domain is set;
-- - a password sign-up with a staff address is refused; a Google sign-in on a Workspace account
--   of the staff domain makes a staff account named <first name> plus the staff ending, with no
--   year of birth, and a personal Google account doesn't;
-- - the staff account is view-only by default: areas without personal data only, never Users,
--   moderation, support or the audit log, and never "act";
-- - on the main site it only reads, as an adult (age_band() 18_plus; account_state() 'staff_account', is_active_member() false),
--   can't report, and members can't message it;
-- - no member username may end in the staff ending, look-alikes included (the brand word itself
--   was already refused anywhere in a member name by reserved_brand_words, S1-E2-04).
-- Personas: adult_writer (…01), teacher (…07), moderator (…10).
-- Test data: made here; rolled back. example.com is a test domain, never the real one, and the
-- staff ending is read from the settings, never typed (CLAUDE.md, names are settings).
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

-- A session as Supabase's tokens carry it: the person and how they signed in, just now.
create function pg_temp.sign_in(persona_id uuid, method text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', persona_id, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', method, 'timestamp', extract(epoch from now())::bigint))
         )::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- A Google sign-in as Supabase Auth records it: the account, then its Google identity, with the
-- Workspace domain (the hd claim) when the Google account belongs to one.
create function pg_temp.google_account(email text, workspace_domain text) returns uuid
language plpgsql as $$
declare
  new_id uuid := gen_random_uuid();
begin
  insert into auth.users (instance_id, id, aud, role, email, email_confirmed_at, raw_app_meta_data,
    raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', new_id, 'authenticated', 'authenticated', email,
    now(), '{"provider": "google", "providers": ["google"]}', '{}', now(), now(), '', '', '', '');
  insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
  values ('google-' || new_id, new_id,
    jsonb_strip_nulls(jsonb_build_object('sub', 'google-' || new_id, 'email', email,
      'email_verified', true, 'custom_claims', case when workspace_domain is null then null
        else jsonb_build_object('hd', workspace_domain) end)),
    'google', now(), now());
  return new_id;
end;
$$;
-- A password sign-up as Supabase Auth inserts it.
create function pg_temp.password_sign_up(email text) returns void language sql as $$
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data,
    raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    email, 'not-a-real-hash', '{"provider": "email", "providers": ["email"]}', '{}', now(), now(),
    '', '', '', '');
$$;
grant execute on all functions in schema pg_temp to authenticated;

create temporary table ids (name text primary key, id uuid);
insert into ids values
  ('adult_writer', '00000000-0000-4000-8000-000000000001'),
  ('teacher', '00000000-0000-4000-8000-000000000007'),
  ('moderator', '00000000-0000-4000-8000-000000000010');
grant select on ids to authenticated;
create temporary table suffix as
  select value #>> '{}' as ending from public.settings where key = 'staff_handle_suffix';
grant select on suffix to authenticated;
create temporary table default_areas as select unnest(public.staff_default_view_areas()) as area;
grant select on default_areas to authenticated;

/* ---------- 1. No staff domain: nothing changes ---------- */

delete from vault.secrets where name = 'staff_email_domain';
select ok(not public.is_staff_email('ann@example.com'), 'without a staff domain, no address is staff');

/* ---------- 2. The staff domain is set ---------- */

select vault.create_secret('example.com', 'staff_email_domain');
select ok(public.is_staff_email(' Ann@Example.COM '), 'an address on the staff domain is staff, however written');
select ok(not public.is_staff_email('ann@example.org'), 'an address on another domain isn''t');

select throws_ok($$ select pg_temp.password_sign_up('bob@example.com') $$, '23514', null,
  'denied: a staff address can''t sign up with a password on the main site');

-- A personal Google account (no Workspace) with any address stays a member sign-up.
insert into ids values ('personal', pg_temp.google_account('carol@gmail.test', null));
select pg_temp.sign_in((select id from ids where name = 'personal'), 'oauth');
select is(public.finish_staff_sign_in(), 'not_staff', 'denied: a personal Google account is not staff');
select pg_temp.as_owner();
select ok(not exists (select 1 from public.profiles where id = (select id from ids where name = 'personal')),
  'and no profile is made for it');

-- The first sign-in on a Workspace account of the staff domain makes the staff account.
insert into ids values ('ann', pg_temp.google_account('ann.lee@example.com', 'example.com'));
select pg_temp.sign_in((select id from ids where name = 'ann'), 'oauth');
select is(public.finish_staff_sign_in(), 'staff', 'allowed: a Workspace sign-in on the staff domain makes a staff account');
select is(public.finish_staff_sign_in(), 'staff', 'signing in again recognises it');
select is((select handle from public.profiles where id = (select id from ids where name = 'ann')),
  'ann' || (select ending from suffix), 'its username is the first name plus the staff ending');
select ok((select birth_year is null and is_staff_account from public.profiles
    where id = (select id from ids where name = 'ann')),
  'it stores no year of birth');
select pg_temp.as_owner();
insert into ids values ('ann2', pg_temp.google_account('ann@example.com', 'example.com'));
select pg_temp.sign_in((select id from ids where name = 'ann2'), 'oauth');
select public.finish_staff_sign_in();
select is((select handle from public.profiles where id = (select id from ids where name = 'ann2')),
  'ann2' || (select ending from suffix), 'a second Ann gets a number before the ending');

/* ---------- 3. View-only by default, no personal data ---------- */

select pg_temp.sign_in((select id from ids where name = 'ann'), 'oauth');
select ok(public.is_staff_session(), 'allowed: the staff account''s Google session is a staff session');
select is(public.age_band(), '18_plus'::public.age_band,
  'allowed: it reads the main site as an adult, with no year of birth stored');
select ok(public.staff_may('settings', 'view'), 'allowed: it views an area without personal data');
select ok(not public.staff_may('settings', 'act'), 'denied: it can''t change anything there');
select ok(not public.staff_may('users', 'view') and not public.staff_may('moderation', 'view')
    and not public.staff_may('support_tickets', 'view') and not public.staff_may('audit_log', 'view'),
  'denied: it sees no Users, moderation, support or audit log');
select ok((select bool_and(areas.access = 'view') and count(*) = (select count(*) from default_areas)
    from public.my_staff_areas() as areas),
  'its menu holds only the default areas, each view-only');

/* ---------- 4. Read-only on the main site ---------- */

select ok(not public.is_active_member(), 'denied: on the main site it can''t write');
select throws_ok($$ select * from public.report_item('profile', 'adult_writer', 'spam') $$, '42501', null,
  'denied: it can''t report on the main site');
select pg_temp.as_owner();
select is(public.account_state((select id from ids where name = 'ann')), 'staff_account'::public.account_status,
  'its account state is staff_account');
select ok(not public.can_message((select id from ids where name = 'adult_writer'), (select id from ids where name = 'ann')),
  'denied: a member can''t message a staff account');
select ok(not public.can_message((select id from ids where name = 'adult_writer'), (select id from ids where name = 'moderator')),
  'denied: nor a staff member with a role');
select ok(public.can_message((select id from ids where name = 'adult_writer'), (select id from ids where name = 'teacher')),
  'allowed: a member still messages another member');

/* ---------- 5. Member usernames ---------- */

select pg_temp.sign_in((select id from ids where name = 'adult_writer'), 'password');
select ok(public.check_handle('reader' || (select ending from suffix)) = 'looks_like_staff'
    and public.check_handle('reader' || replace((select ending from suffix), 'o', '0')) = 'looks_like_staff',
  'denied: a member username can''t end in the staff ending, look-alikes included');
select is(public.check_handle('quiet_reader'), 'ok', 'allowed: an ordinary member username is fine');

select * from finish();
rollback;
