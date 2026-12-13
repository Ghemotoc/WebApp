-- Database tests for SOCIAL-3: a Google, Apple, Microsoft or Discord log-in joins the account that
-- already has the same email, when the provider verified that email (Robert, decision card,
-- 12 Dec 2026 17:56 UTC; migration 20270205101126).
-- What it proves:
-- - a provider identity with email_verified true and the account's confirmed email joins on its own
--   (Google, Apple with the email in other capitals, Discord);
-- - it is refused when the provider didn't verify the email, when the email differs, or when the
--   account never confirmed its email, so nobody takes over an account with an email they don't own;
-- - Microsoft ("azure") joins only with the xms_edov claim (email domain owner verified) as true;
-- - provider_email_verified_for_link() is internal: members can't call it.
-- The S1-E2-09 rule (no email, no request from Settings: refused) stays tested in 203.
-- How log-ins are simulated: inserts into auth.identities, the way Supabase Auth writes them, for
-- seed personas whose emails are <persona>@personas.test.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- A provider identity as Supabase Auth writes it: identity_data holds the provider's email and its
-- own verified flag, normalised by Supabase Auth to email_verified.
create function pg_temp.add_identity(
  persona_id uuid, provider text, email text, email_verified boolean, extra jsonb default '{}'
) returns void language sql as $$
  insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
  values (provider || '-' || persona_id, persona_id,
    jsonb_build_object('sub', provider || '-' || persona_id, 'email', email,
      'email_verified', email_verified) || extra,
    provider, now(), now());
$$;

/* ---------- 1. The same verified email joins on its own ---------- */

-- adult_writer (…01) has the confirmed email adult_writer@personas.test.
select lives_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000001', 'google',
    'adult_writer@personas.test', true) $$,
  'Google joins the account with the same email when Google verified it');
select lives_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000007', 'apple',
    'Teacher@Personas.test', true) $$,
  'Apple joins too, whatever the capitals in the email');
select lives_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000015', 'discord',
    'blocker@personas.test', true) $$,
  'Discord joins when Discord verified the email');

/* ---------- 2. Anything less is refused ---------- */

select throws_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000013', 'google',
    'suspended_user@personas.test', false) $$,
  '23514', null, 'an email the provider didn''t verify never joins');
select throws_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000013', 'google',
    'someone.else@example.com', true) $$,
  '23514', null, 'a verified email that isn''t the account''s never joins');

-- An account that never confirmed its email (a stranger may have typed someone else's address).
update auth.users set email_confirmed_at = null where id = '00000000-0000-4000-8000-000000000014';
select throws_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000014', 'google',
    'banned_user@personas.test', true) $$,
  '23514', null, 'an account that never confirmed its email doesn''t collect a provider log-in');

/* ---------- 3. Microsoft needs xms_edov ---------- */

select throws_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000006', 'azure',
    'failed_check@personas.test', true) $$,
  '23514', null, 'Microsoft without xms_edov never joins on its own (nOAuth)');
select lives_ok($$ select pg_temp.add_identity('00000000-0000-4000-8000-000000000006', 'azure',
    'failed_check@personas.test', true, '{"custom_claims": {"xms_edov": true}}') $$,
  'Microsoft joins when the domain owner verified the email');

/* ---------- 4. Internal only ---------- */

select ok(not has_function_privilege('authenticated',
    'public.provider_email_verified_for_link(text, uuid, jsonb)', 'execute'),
  'members can''t call provider_email_verified_for_link()');

select * from finish();
rollback;
