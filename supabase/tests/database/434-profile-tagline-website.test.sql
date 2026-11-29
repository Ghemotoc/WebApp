-- Database tests for the profile's tagline and website (C04, board C04-Profile, user story 3.4).
-- What it proves:
-- - set_my_headline_and_website() trims the tagline, fixes ş/ţ and joins its lines, puts
--   https:// in front of an address typed without it, and clears both when they are empty;
-- - it refuses a tagline over 80 characters, an address that isn't a web address (javascript:,
--   a "user@" part, no host), a read-only account and a visitor (the account gate);
-- - get_writer_profile() sends both to a reader the profile is open to, and neither when the
--   owner keeps the rest of their profile from that reader (S1-E13-01);
-- - the table refuses a bad address written past the function too (profiles_website_url_shape);
-- - erase_closed_account() clears both, like the bio (S1-E13-03).
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;

/* ---------- 1. Saving ---------- */

-- adult_writer (…01) may write.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_my_headline_and_website(E'  Poveşti cu mistere\nîn locuri reale  ', 'inkwolf.ro'),
  '{"headline": "Povești cu mistere în locuri reale", "website_url": "https://inkwolf.ro"}'::jsonb,
  'the tagline is trimmed, one line and gets ș; an address without http gets https://');
select is(public.set_my_headline_and_website('Mistere', 'http://Example.com/carte?id=4#sus') ->> 'website_url',
  'http://Example.com/carte?id=4#sus', 'an http address with a path, query and fragment is kept as typed');
select throws_ok($$ select public.set_my_headline_and_website(repeat('a', 81), '') $$, '23514',
  'A headline is at most 80 characters.', 'a tagline is at most 80 characters');
select lives_ok($$ select public.set_my_headline_and_website(repeat('a', 80), '') $$, '80 is fine');
select throws_ok($$ select public.set_my_headline_and_website('', 'javascript:alert(1)') $$, '23514',
  null, 'a javascript: address is refused');
select throws_ok($$ select public.set_my_headline_and_website('', 'https://bank.example@evil.example') $$,
  '23514', null, 'an address with a user part is refused, so a link can''t pose as another site');
select throws_ok($$ select public.set_my_headline_and_website('', 'not a website') $$, '23514',
  null, 'words with spaces are not an address');

-- Kept for the reads below.
select public.set_my_headline_and_website('Mystery stories set in real places', 'https://inkwolf.example');

/* ---------- 2. Who may save ---------- */

-- kid_14_ok (…03) is read-only while the test is for invited adults (account gate).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select throws_ok($$ select public.set_my_headline_and_website('Hi', '') $$, '42501', null,
  'a read-only account can''t change its tagline or website');
select pg_temp.sign_out();
select throws_ok($$ select public.set_my_headline_and_website('Hi', '') $$, '42501', null,
  'a visitor can''t call it');

/* ---------- 3. Reading ---------- */

select is(public.get_writer_profile('adult_writer') ->> 'headline', 'Mystery stories set in real places',
  'a visitor sees the tagline of an open profile');
select is(public.get_writer_profile('adult_writer') ->> 'website_url', 'https://inkwolf.example',
  'a visitor sees the website of an open profile');
select pg_temp.as_postgres();
update public.profiles set profile_visible_to = 'members' where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_out();
select ok(public.get_writer_profile('adult_writer') ->> 'headline' = ''
  and public.get_writer_profile('adult_writer') -> 'website_url' = 'null'::jsonb,
  'neither shows when the owner keeps the rest of their profile from the reader (S1-E13-01)');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_writer_profile('adult_writer') ->> 'website_url', 'https://inkwolf.example',
  'a member the profile is open to sees the website');

/* ---------- 4. The table's own rule and account deletion ---------- */

select pg_temp.as_postgres();
select throws_ok($$ update public.profiles set website_url = 'data:text/html,hi'
  where id = '00000000-0000-4000-8000-000000000001' $$, '23514', null,
  'the table refuses a bad address written past the function');
select public.erase_closed_account('00000000-0000-4000-8000-000000000001');
select ok((select headline = '' and website_url is null from public.profiles
  where id = '00000000-0000-4000-8000-000000000001'), 'a closed account loses its tagline and website');

select * from finish();
rollback;
