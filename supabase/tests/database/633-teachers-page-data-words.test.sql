-- Database tests for the teachers page's words about students' data (story S1-E11-63; migration
-- s1_e11_60_guides_and_teachers_data).
-- What it proves: /c/teachers no longer promises a data agreement, that data never leaves the EU or
-- that no real names are stored, in English and Romanian; it says what the Privacy notice says; the
-- line about certificates stays; and the page still passes the checks Publish runs.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- The live page's text in one language, every block together.
create function pg_temp.teachers_words(wanted_language text) returns text
language sql as $$
  select string_agg((blocks.block -> wanted_language)::text, ' ' order by blocks.place)
  from public.landing_pages as pages
  cross join lateral jsonb_array_elements(
    (public.landing_page_live_version(pages.id)).content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = 'teachers';
$$;

select ok(
  pg_temp.teachers_words('en') !~ '(under a data|processing agreement|stays in the EU|No real names stored|store no real names)',
  'the English page makes none of the old promises');

select ok(
  pg_temp.teachers_words('ro') !~ '(acord de prelucrare|rămân în UE|stau în UE|păstrăm nume reale)',
  'the Romanian page makes none of the old promises');

-- The hero, the box and the answer.
select is(
  (select count(*) from regexp_matches(pg_temp.teachers_words('en'),
     'Students’ data is stored in the EU|We never ask for real names|Where is students’ data stored', 'g')),
  6::bigint, 'the English page says the new words in the hero, the box and the answer');

select is(
  (select count(*) from regexp_matches(pg_temp.teachers_words('ro'),
     'Datele elevilor sunt stocate în UE|Nu cerem niciodată nume reale|Unde sunt stocate datele elevilor', 'g')),
  6::bigint, 'the Romanian page says the new words in the same places');

select ok(
  pg_temp.teachers_words('en') like '%Real names only at export, never stored.%',
  'the line about certificates stays');

select is(
  (select cardinality(public.landing_page_problems(pages.page_type,
     (public.landing_page_live_version(pages.id)).content))
   from public.landing_pages as pages where pages.slug = 'teachers'),
  0, 'the page passes the checks Publish runs');

select * from finish();
rollback;
