-- Database tests for the ad pause (ADS-PAUSE; Robert, 9 Dec 2026: AdSense did not approve the
-- site, so no ads until about 1,000 members post regularly; the placeholders come off).
-- What it proves:
-- - the `ads_paused` flag exists and is public, so the front end can read it;
-- - while it is on, a visitor and a signed-in member get no page slots at all, even with our own
--   "From us" ads ready, and the wide reader's rails answer null even with AdSense set up;
-- - once it is off, the same page fills its slots again (the seed keeps it off locally, so every
--   other ad test still runs with ads on);
-- - no client role can ask ads_are_barred() directly.
-- Personas: adult_writer (…01). Test data: flags and settings changed here; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_visitor() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "anon"}', true), set_config('role', 'anon', true);
$$;
-- How many slots Read (discover) answers with an ad in them.
create function pg_temp.filled_discover_slots() returns integer language sql as $$
  select count(*)::integer
  from jsonb_array_elements(public.page_ads('discover', '{}'::jsonb)) as slot
  where slot -> 'ad' <> 'null'::jsonb;
$$;
grant execute on function pg_temp.filled_discover_slots() to anon, authenticated;

-- Step 1: the flag is there and public.
select ok(exists (select 1 from public.feature_flags where key = 'ads_paused' and is_public),
  'the ads_paused flag exists and the front end may read it');

-- Step 2: AdSense on and set up, so only the pause can keep the rails empty.
update public.feature_flags set is_enabled = true where key = 'ad_network';
update public.settings set value = '"ca-pub-1234567890123456"'::jsonb where key = 'ad_network_publisher_id';
update public.settings set value = '"1234567890"'::jsonb where key = 'ad_network_slot_id';

-- Step 3: ads on (the seed's local value): the page fills its slots (allowed).
update public.feature_flags set is_enabled = false where key = 'ads_paused';
select pg_temp.as_visitor();
select cmp_ok(pg_temp.filled_discover_slots(), '>', 0,
  'with ads not paused, a visitor on Read gets filled ad slots');
reset role;

-- Step 4: ads paused: nothing for a visitor or a member, on pages or in the reader's rails (denied).
update public.feature_flags set is_enabled = true where key = 'ads_paused';
select pg_temp.as_visitor();
select is(public.page_ads('discover', '{}'::jsonb), '[]'::jsonb,
  'while ads are paused, a visitor on Read gets no ad slots at all');
select is(public.reader_rail_ad('{}'::jsonb), null,
  'while ads are paused, a visitor gets no reader rail even with AdSense set up');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.page_ads('story', jsonb_build_object('story_slug', 'statia-meteo-seed01')), '[]'::jsonb,
  'while ads are paused, a signed-in member on a story page gets no ad slots');
select is(public.reader_rail_ad(jsonb_build_object('story_slug', 'statia-meteo-seed01')), null,
  'while ads are paused, a signed-in member gets no reader rail');
reset role;

-- Step 5: switching the pause off brings ads straight back (allowed again).
update public.feature_flags set is_enabled = false where key = 'ads_paused';
select pg_temp.as_visitor();
select cmp_ok(pg_temp.filled_discover_slots(), '>', 0,
  'switching the pause off brings the ad slots back');
reset role;

-- Step 6: the gate stays internal.
select pg_temp.as_visitor();
select throws_ok($$ select public.ads_are_barred('{}'::jsonb) $$, '42501', null,
  'a visitor can''t ask ads_are_barred() directly');
reset role;

select * from finish();
rollback;
