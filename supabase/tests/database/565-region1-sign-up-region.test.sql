-- Database tests for REGION-1: sign-up records the province or state of the connection, so the
-- regions with their own age rules apply (child-safety bug, 22 Dec 2026).
-- What it proves:
-- - only a genuine region token, at most 10 minutes old and for the sign-up's own country, counts;
-- - a 13-year-old in Quebec waits for a parent and one in Ontario doesn't; Florida refuses a
--   13-year-old and lets a 14-year-old in to wait for a parent;
-- - in Canada and the US a region that can't be read takes the country's strictest ages;
-- - a region without its own rule is not kept, and the token leaves the login's sign-up data,
--   also when Supabase Auth writes its own copy back;
-- - the "not known" rules are at least as strict as every region of their country;
-- - a deleted account keeps no region;
-- - staff can correct the region, with the age rule checked, a log entry and the consent it asks for.
-- Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(35);

-- Minors may join, a parent's consent is asked and the date of birth is used, as on the live site.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'invite_only', 'waitlist');
update public.feature_flags set is_enabled = true where key in ('parental_consent', 'date_of_birth_rules');
select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';

-- A signed token as server/signup-context.ts makes it, for the text before the time.
create function pg_temp.signed(start text, seconds_ago integer default 5, secret text default 'test-signup-secret')
returns text language sql as $$
  select part || '.' || encode(extensions.hmac(part, secret, 'sha256'), 'hex')
  from (select start || '.' || (extract(epoch from now())::bigint - seconds_ago)::text as part) as signed_part;
$$;

-- Signs someone of this age up from a country, with a region token (or none), and gives their ID.
create function pg_temp.sign_up(email text, age integer, country text, region_token text)
returns uuid language sql as $$
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data,
    raw_user_meta_data, email_confirmed_at, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    email, 'not-a-real-hash', '{"provider": "email", "providers": ["email"]}',
    jsonb_build_object(
      'birth_date', ((now() at time zone 'Europe/Bucharest')::date - make_interval(years => age))::date::text,
      'signup_context', pg_temp.signed('v1.' || country), 'signup_region', region_token,
      'accepted_terms_version_id', (select versions.id from public.legal_document_versions as versions
        join public.legal_documents as documents on documents.id = versions.document_id
        where documents.slug = 'terms' and versions.language = 'en'
          and versions.published_at <= now() order by versions.published_at desc limit 1),
      'accepted_privacy_version_id', (select versions.id from public.legal_document_versions as versions
        join public.legal_documents as documents on documents.id = versions.document_id
        where documents.slug = 'privacy' and versions.language = 'en'
          and versions.published_at <= now() order by versions.published_at desc limit 1)),
    now(), now(), now(), '', '', '', '')
  returning id;
$$;

create function pg_temp.id_of(address text) returns uuid language sql as $$
  select users.id from auth.users where users.email = address;
$$;
create function pg_temp.region_of(address text) returns text language sql as $$
  select profiles.legal_region_code from public.profiles where profiles.id = pg_temp.id_of(address);
$$;

/* ---------- 1. The token ---------- */

select is(public.verified_signup_region(pg_temp.signed('r1.CA.QC'), 'CA'), 'QC', 'a fresh, signed token gives the region');
select is(public.verified_signup_region(pg_temp.signed('r1.CA.QC', 700), 'CA'), null, 'a token older than 10 minutes gives none');
select is(public.verified_signup_region(pg_temp.signed('r1.CA.QC', 5, 'guessed'), 'CA'), null, 'a forged token gives none');
select is(public.verified_signup_region(pg_temp.signed('r1.CA.QC'), 'US'), null, 'a token for another country gives none');
select is(public.verified_signup_region('QC', 'CA'), null, 'a bare code gives none');
select is(public.sign_up_region('CA', pg_temp.signed('r1.CA.ON')), '', 'a region without its own rule is not kept');
select is(public.sign_up_region('CA', null), 'ZZ', 'a Canadian region that can''t be read is "not known"');
select is(public.sign_up_region('SE', null), '', 'a country without regional rules keeps no region');
select is(public.sign_up_region(null, null), '', 'an unknown country keeps no region');

/* ---------- 2. Sign-up ---------- */

select lives_ok($$ select pg_temp.sign_up('qc13@example.com', 13, 'CA', pg_temp.signed('r1.CA.QC')) $$, 'a 13-year-old in Quebec may join');
select is(pg_temp.region_of('qc13@example.com'), 'QC', 'with Quebec on the account');
select is(public.account_state(pg_temp.id_of('qc13@example.com')), 'awaiting_parental_consent', 'and waits for a parent');
select lives_ok($$ select pg_temp.sign_up('on13@example.com', 13, 'CA', pg_temp.signed('r1.CA.ON')) $$, 'a 13-year-old in Ontario may join');
select ok(not public.needs_country_consent(pg_temp.id_of('on13@example.com')), 'and needs no parent (Canada: 13)');
select lives_ok($$ select pg_temp.sign_up('ca13@example.com', 13, 'CA', null) $$, 'a 13-year-old somewhere in Canada may join');
select is(public.account_state(pg_temp.id_of('ca13@example.com')), 'awaiting_parental_consent', 'and waits for a parent, the strictest rule');
select throws_ok($$ select pg_temp.sign_up('fl13@example.com', 13, 'US', pg_temp.signed('r1.US.FL')) $$, '23514',
  'Sign-up refused by the market rules: under_market_age.', 'Florida refuses a 13-year-old');
select lives_ok($$ select pg_temp.sign_up('fl14@example.com', 14, 'US', pg_temp.signed('r1.US.FL')) $$, 'and lets a 14-year-old join');
select is(public.account_state(pg_temp.id_of('fl14@example.com')), 'awaiting_parental_consent', 'who waits for a parent');
select throws_ok($$ select pg_temp.sign_up('us13@example.com', 13, 'US', null) $$, '23514',
  'Sign-up refused by the market rules: under_market_age.', 'an unknown US state refuses a 13-year-old');
select lives_ok($$ select pg_temp.sign_up('ny13@example.com', 13, 'US', pg_temp.signed('r1.US.NY')) $$, 'New York takes the federal ages');

/* ---------- 3. What is kept ---------- */

update auth.users set raw_user_meta_data = raw_user_meta_data || '{"signup_region": "r1.US.NY.1.x"}'
  where email = 'ny13@example.com';
select is((select count(*)::integer from auth.users where raw_user_meta_data ? 'signup_region'), 0,
  'the region token leaves the sign-up data, also when Supabase Auth writes it back');
select is(pg_temp.region_of('ny13@example.com'), '', 'and New York is not kept on the account');
select is_empty($$
  select regional.name from public.country_age_rules as regional
  join public.country_age_rules as unknown on unknown.country_code = regional.country_code and unknown.region_code = 'ZZ'
  where greatest(regional.minimum_age, regional.signup_blocked_below) > greatest(unknown.minimum_age, unknown.signup_blocked_below)
     or regional.parental_consent_below > unknown.parental_consent_below $$,
  'the "not known" rules are at least as strict as every region of their country');
create temporary table erased as select pg_temp.id_of('qc13@example.com') as id;
select public.erase_closed_account((select erased.id from erased));
select is((select profiles.legal_region_code from public.profiles join erased on erased.id = profiles.id), '',
  'a deleted account keeps no region');

/* ---------- 4. Staff correct the region ---------- */

-- The seeded moderator signs in, as in pgTAP 432.
create temporary table corrected as
  select pg_temp.id_of('on13@example.com') as ontario, pg_temp.id_of('fl14@example.com') as florida,
         pg_temp.id_of('ny13@example.com') as new_york;
grant select on corrected to authenticated;
create function pg_temp.sign_in(user_id uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select details.legal_region_code from corrected, public.admin_member_details(corrected.florida) as details),
  'FL', 'staff see the region on the account');
select is((select public.admin_set_member_detail(corrected.ontario, 'country', 'ca-qc', 'Lives in Quebec') from corrected),
  'CA-QC', 'a moderator corrects the province');
select throws_ok($$ select public.admin_set_member_detail(corrected.ontario, 'country', 'CA-QC', 'Again') from corrected $$,
  '23514', 'That is already the account''s value.', 'the same province again is no change');
select throws_ok($$ select public.admin_set_member_detail(corrected.new_york, 'country', 'US-FL', 'Lives in Florida') from corrected $$,
  '23514', 'That value can''t be saved: under_country_age.', 'a 13-year-old can''t be moved to Florida');
select throws_ok($$ select public.admin_set_member_detail(corrected.new_york, 'country', 'US-NY', 'Lives there') from corrected $$,
  '23514', 'That value can''t be saved: unknown_country.', 'a state without its own rule is not kept');
select lives_ok($$ select public.admin_set_member_detail(corrected.florida, 'country', 'US', 'Moved to New York') from corrected $$,
  'and a state without its own rule is saved as the country alone');
select pg_temp.sign_out();

select is(pg_temp.region_of('on13@example.com'), 'QC', 'the corrected province is on the account');
select ok(public.needs_country_consent((select corrected.ontario from corrected)), 'which now needs a parent');
select is(pg_temp.region_of('fl14@example.com'), '', 'and the cleared state is gone');
select is((select changes.before_value || ' to ' || changes.after_value from public.profile_staff_changes as changes, corrected
  where changes.user_id = corrected.ontario), 'CA to CA-QC', 'the change record keeps both values');

select * from finish();
rollback;
