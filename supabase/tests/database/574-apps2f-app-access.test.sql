-- Database tests for who may use the apps (APPS-2f; Robert, 1 Dec 2026: staff never in any app).
-- What it proves:
-- - a member may use the apps; a staff account may not, and neither may a staff address that has
--   no profile yet;
-- - an account without a profile is told it still has to join;
-- - a member reads only their own reading languages;
-- - a signed-out visitor is refused both functions.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- The staff domain is a Vault secret; this test sets its own inside the rolled-back transaction.
delete from vault.secrets where name = 'staff_email_domain';
select vault.create_secret('staff.test', 'staff_email_domain');

-- Two Google accounts with no profile yet: one ordinary, one on the staff domain.
insert into auth.users (id, email, raw_app_meta_data) values
  ('57400000-0000-4000-8000-000000000001', 'new.reader@example.test', '{"provider": "google"}'),
  ('57400000-0000-4000-8000-000000000002', 'ana@staff.test', '{"provider": "google"}');

-- A member whose account is marked as staff.
update public.profiles set is_staff_account = true where id = '00000000-0000-4000-8000-000000000002';

set local role authenticated;

select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000001');
select is(public.my_app_access(), 'member', 'a member may use the apps');
select is(public.my_reading_languages(), null::text[], 'a member who picked nothing gets the default');
select public.set_my_reading_languages(array['sv', 'en']);
select is(public.my_reading_languages(), array['sv', 'en'], 'a member reads the languages they picked');

select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
select is(public.my_app_access(), 'website_only', 'a staff account is sent to the website');

select pg_temp.sign_in_as('57400000-0000-4000-8000-000000000001');
select is(public.my_app_access(), 'not_joined', 'an account with no profile still has to join');

select pg_temp.sign_in_as('57400000-0000-4000-8000-000000000002');
select is(public.my_app_access(), 'website_only', 'a staff address with no profile is sent to the website');

set local role anon;
select throws_ok('select public.my_app_access()', '42501', null, 'a visitor can''t ask about app access');
select throws_ok('select public.my_reading_languages()', '42501', null, 'a visitor has no reading languages');

select * from finish();
rollback;
