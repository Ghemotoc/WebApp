-- Database tests for the wide reader's advert rails (bundle WIDE-2; board B18-ReaderWide,
-- approved by Robert, 27 Nov 2026, 17:47 UTC).
-- What it proves:
-- - reader_rail_ad() answers null while the ad network is off or not set up: the rails are
--   AdSense's only and switch on with it;
-- - once the network is ready, a signed-in adult gets the network's ad, with the account and the
--   ad unit and nothing about the reader;
-- - a story labelled Erotica and a story shared only with a class get none, as with every other
--   ad (network_ads_barred(), ads_are_barred()); a reader aged 13 to 15 gets them (ADS; Robert,
--   2 Dec 2026: non-personalised ads for under-16s);
-- - a signed-out visitor gets them too, reading a free classic for example (ADS).
-- Personas: adult_writer (…01), kid_14_ok (…03).
-- Test data: settings, flags and stories changed here; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The rail's ad for a story's chapter, as its reader asks for it.
create function pg_temp.rail(slug text) returns jsonb language sql as $$
  select public.reader_rail_ad(jsonb_build_object('story_slug', slug, 'language', 'ro'));
$$;
grant execute on function pg_temp.rail(text) to authenticated;

-- Step 1: off by default, so the rails stay empty (denied while AdSense isn't live).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rail('statia-meteo-seed01'), null, 'denied: with the ad network off the rails stay empty');
reset role;
update public.feature_flags set is_enabled = true where key = 'ad_network';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rail('statia-meteo-seed01'), null, 'denied: switched on without an account set up, still empty');
reset role;

-- Step 2: set up properly, a signed-in adult gets the network's ad (allowed).
update public.settings set value = '"ca-pub-1234567890123456"'::jsonb where key = 'ad_network_publisher_id';
update public.settings set value = '"1234567890"'::jsonb where key = 'ad_network_slot_id';
update public.stories set rating = '18_plus', genre_slugs = '{romance}' where slug = 'statia-meteo-seed01';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rail('statia-meteo-seed01') - array['page_slug', 'title_ro', 'title_en'],
  '{"key": "network", "kind": "network", "label": "ad", "slot_id": "1234567890", "publisher_id": "ca-pub-1234567890123456"}'::jsonb,
  'allowed: a signed-in adult gets the network''s ad, with only the account and the ad unit');
reset role;

-- Step 3: the same bars as every other ad.
update public.stories set genre_slugs = '{erotica}' where slug = 'statia-meteo-seed01';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rail('statia-meteo-seed01'), null, 'denied: a story labelled Erotica has no rails');
reset role;
update public.stories set genre_slugs = '{romance}', class_only = true where slug = 'statia-meteo-seed01';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rail('statia-meteo-seed01'), null, 'denied: a story shared only with a class has no rails (Q70)');
reset role;
update public.stories set class_only = false where slug = 'statia-meteo-seed01';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select isnt(pg_temp.rail('statia-meteo-seed02'), null, 'allowed: a reader aged 13 to 15 gets the rails (ADS)');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select isnt(pg_temp.rail('statia-meteo-seed02'), null, 'allowed: an adult on an All ages story gets the rails');
reset role;

-- Step 4: a visitor gets the rails too (ADS; Robert, 2 Dec 2026).
set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
select isnt(public.reader_rail_ad(jsonb_build_object('story_slug', 'statia-meteo-seed02')), null,
  'allowed: a signed-out visitor gets the rails');
reset role;

select * from finish();
rollback;
