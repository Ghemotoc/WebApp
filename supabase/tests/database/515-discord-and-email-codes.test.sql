-- Database tests for Discord and log-in codes (SOCIAL-2, migration …101058).
-- What it proves: Discord counts as a sign-in provider (is_social_provider), Facebook doesn't
-- (Robert, 12 Dec 2026, 07:19 UTC: "Don't do Facebook"); the two new switches exist and are
-- public, so the log-in page reads them signed out (policy feature_flags_select_public, allowed),
-- while a private flag stays hidden (denied). The values aren't checked: supabase/seed.sql turns
-- both switches off locally, and Privacy 1.2's migration turns Discord on live (LEGAL, 12 Dec 2026).
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- 1 and 2. Discord is a provider; Facebook is not.
select ok(public.is_social_provider('discord'), 'Discord counts as a sign-in provider');
select ok(not public.is_social_provider('facebook'), 'Facebook is not a sign-in provider');

-- 3. Both switches exist and are public.
select results_eq(
  $$ select key, is_public from public.feature_flags
     where key in ('social_login_discord', 'email_code_login') order by key $$,
  $$ values ('email_code_login', true), ('social_login_discord', true) $$,
  'the Discord and email-code switches exist and are public'
);

-- 4. Signed out, a visitor reads both (feature_flags_select_public, allowed).
set local role anon;
select is(
  (select count(*)::int from public.feature_flags
   where key in ('social_login_discord', 'email_code_login')),
  2,
  'allowed: feature_flags_select_public: a signed-out visitor reads both switches'
);
reset role;

-- 5. A private flag stays hidden from the same visitor (feature_flags_select_public, denied).
insert into public.feature_flags (key, is_enabled, is_public, description)
values ('example_private_code_flag', true, false, 'Test only');
set local role anon;
select is_empty(
  $$ select key from public.feature_flags where key = 'example_private_code_flag' $$,
  'denied: feature_flags_select_public: a signed-out visitor cannot read a private flag'
);
reset role;

select * from finish();
rollback;
