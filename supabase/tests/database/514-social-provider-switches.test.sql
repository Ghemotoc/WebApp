-- Database tests for the per-provider sign-in switches (SOCIAL-1, migration …101101).
-- What it proves: the three switches exist and are public, so the log-in and join pages read them
-- signed out (policy feature_flags_select_public, allowed), while a private flag stays hidden
-- (denied); and the live migration left Apple off. Google, Microsoft and social_login are on
-- live; supabase/seed.sql turns them off again locally, so this test checks only what the seed
-- doesn't touch.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- 1. The three switches exist and are public (LEGAL 1.2's Discord switch, migration 101100, is
--    SOCIAL-2's and is checked there).
select results_eq(
  $$ select key, is_public from public.feature_flags
     where key in ('social_login_apple', 'social_login_google', 'social_login_microsoft')
     order by key $$,
  $$ values ('social_login_apple', true), ('social_login_google', true),
            ('social_login_microsoft', true) $$,
  'the three provider switches exist and are public'
);

-- 2. Signed out, a visitor reads every switch (feature_flags_select_public, allowed).
set local role anon;
select is(
  (select count(*)::int from public.feature_flags
   where key in ('social_login', 'social_login_google', 'social_login_microsoft',
                 'social_login_apple')),
  4,
  'allowed: feature_flags_select_public: a signed-out visitor reads social_login and each provider switch'
);
reset role;

-- 3. A private flag stays hidden from the same visitor (feature_flags_select_public, denied).
insert into public.feature_flags (key, is_enabled, is_public, description)
values ('example_private_social_flag', true, false, 'Test only');
set local role anon;
select is_empty(
  $$ select key from public.feature_flags where key = 'example_private_social_flag' $$,
  'denied: feature_flags_select_public: a signed-out visitor cannot read a private flag'
);
reset role;

-- 4. Apple stays off: its developer account doesn't exist yet (Robert, 12 Dec 2026).
select is(
  (select is_enabled from public.feature_flags where key = 'social_login_apple'),
  false,
  'Continue with Apple stays switched off'
);

select * from finish();
rollback;
