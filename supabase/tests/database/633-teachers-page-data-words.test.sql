-- Database tests for the teachers page's words about students' data (story S1-E11-63; migration
-- s1_e11_60_guides_and_teachers_data).
-- What it proves: /c/teachers no longer promises a data agreement, that data never leaves the EU or
-- that no real names are stored, in English and Romanian; it says what the Privacy notice says and
-- that names typed on certificates are never saved (words of S1-E11-96); and the page still passes
-- the checks Publish runs.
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

-- What an account holds and where it is kept.
select ok(
  pg_temp.teachers_words('en')
    like '%We keep a username, an email address and a date of birth, stored in the EU, in Ireland.%',
  'the English page says what is kept and where');

select ok(
  pg_temp.teachers_words('ro')
    like '%Păstrăm numele de utilizator, adresa de email și data nașterii, în UE, în Irlanda.%',
  'the Romanian page says the same');

select ok(
  pg_temp.teachers_words('en') like '%type real names for the printed copies, and {{productName}} never saves them.%',
  'the page says that names typed on certificates are never saved');

select is(
  (select cardinality(public.landing_page_problems(pages.page_type,
     (public.landing_page_live_version(pages.id)).content))
   from public.landing_pages as pages where pages.slug = 'teachers'),
  0, 'the page passes the checks Publish runs');

select * from finish();
rollback;
