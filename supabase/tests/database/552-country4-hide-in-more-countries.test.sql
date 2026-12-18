-- Database test: a story may be hidden in up to 250 countries (COUNTRY-4; migration
-- 20270205101227_country4_hide_in_more_countries; the classics loader, 18 Dec 2026: classics free
-- only in the US are hidden in up to 243 countries).
-- Covers: clean_country_codes() keeps 250 codes and refuses 251; the stories check takes 250
-- codes and refuses 251.
-- No policy or table is added, so there is no allowed and denied pair; the 250 and 251 cases
-- below play that part. Test data: made-up two-letter codes (AA, AB, …), which the check accepts
-- as it only checks their shape, on the seed's story seed01; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- A list of the first how_many two-letter codes in alphabetical order: AA, AB, …, AZ, BA, …
create function pg_temp.made_up_codes(how_many integer) returns text[]
language sql immutable as $$
  select array(select chr(65 + position / 26) || chr(65 + position % 26)
               from generate_series(0, how_many - 1) as position order by position);
$$;

-- 1 and 2. The cleaner keeps 250 codes and refuses the 251st.
select is(
  cardinality(public.clean_country_codes(pg_temp.made_up_codes(250))), 250,
  'clean_country_codes() keeps a list of 250 countries');

select throws_ok(
  $$ select public.clean_country_codes(pg_temp.made_up_codes(251)) $$,
  '23514', 'Choose at most 250 countries.',
  'clean_country_codes() refuses 251 countries');

-- 3 and 4. A story takes 250 hidden countries and refuses 251.
select lives_ok(
  $$ update public.stories set hidden_in_countries = pg_temp.made_up_codes(250)
     where stories.id = '00000000-0000-4000-9000-000000000001' $$,
  'a story can be hidden in 250 countries');

select throws_like(
  $$ update public.stories set hidden_in_countries = pg_temp.made_up_codes(251)
     where stories.id = '00000000-0000-4000-9000-000000000001' $$,
  '%stories_hidden_in_countries_are_codes%',
  'a story cannot be hidden in 251 countries');

select * from finish();
rollback;
