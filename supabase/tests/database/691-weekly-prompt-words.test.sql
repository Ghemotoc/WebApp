-- Database tests for the words of the 26 weekly writing prompts (S1-E11-104, part 2).
-- What it proves:
-- - there is one prompt for every week from 4 January to 28 June 2027, each on a Monday;
-- - each has its words and its short name in all ten languages of the site, all different;
-- - no translation is the English text left in place, and Romanian is written
--   with the comma letters (ș and ț);
-- - the weeks of 4 and 11 January have their newer words and kept their short names (S1-E11-132);
-- - the hub hands the week's prompt out in the language of the page.
-- Personas: adult_writer (…01). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

-- The loaded prompts: weekly, and inside the half year the migration covers.
create temporary view loaded as
  select * from public.writing_prompts
  where prompt_kind = 'weekly' and deleted_at is null
    and starts_on between date '2027-01-04' and date '2027-06-28';

/* ---------- 1. The weeks ---------- */

select is((select count(*)::integer from loaded), 26, 'there are 26 weekly prompts');
select is_empty(
  $$ select week::date from generate_series(date '2027-01-04', date '2027-06-28', interval '7 days') as week
     except select starts_on from loaded $$,
  'every week from 4 January to 28 June 2027 has a prompt, and each starts on a Monday');

/* ---------- 2. The languages ---------- */

select is_empty(
  $$ select starts_on from loaded where not other_words ?& array['sv','nb','da','de','fr','es','it','pt'] $$,
  'every prompt has its words in the eight languages beside English and Romanian');
select is_empty($$ select starts_on from loaded where prompt_ro is null $$,
  'every prompt has its words in Romanian');
select is_empty(
  $$ select starts_on from loaded
     where not tag_names ?& array['en','ro','sv','nb','da','de','fr','es','it','pt'] $$,
  'every prompt has a short name in all ten languages');
select is_empty(
  $$ select starts_on, words.key from loaded cross join lateral jsonb_each_text(other_words) as words
     where words.value = loaded.prompt_en or words.value <> btrim(words.value) $$,
  'no translation is the English text or has loose spaces around it');
select is(
  (select count(distinct prompt_en)::integer from loaded), 26, 'no two weeks have the same words');
select is_empty(
  $$ select starts_on from loaded where prompt_ro ~ '[şţŞŢ]' or tag_names ->> 'ro' ~ '[şţŞŢ]' $$,
  'Romanian uses the letters with a comma below');

/* ---------- 3. The newer words of the first two weeks (S1-E11-132) ---------- */

select is(
  (select count(*)::integer from loaded
   where starts_on in (date '2027-01-04', date '2027-01-11')
     and prompt_en ~ '(Strike a bargain|Break the silence)'
     and prompt_ro ~ '(Cât costă tăcerea|Rupe tăcerea)'),
  2, 'the first two weeks have their newer words in English and Romanian');
select is(
  (select count(distinct words.value)::integer from loaded
   cross join lateral jsonb_each_text(other_words) as words
   where starts_on in (date '2027-01-04', date '2027-01-11')
     and words.value ~ '(Köpslå|hestehandel|handel af|Feilsche|Marchande|Regatea|Contratta|Barganhe|tystnaden|tausheten|tavsheden|Schweigen\. Wie|Brise le|Rompe el|Rompi il|Quebre o)'),
  16, 'and in the eight other languages');
select is(
  (select array_agg(tag_names ->> 'en' order by starts_on) from loaded
   where starts_on in (date '2027-01-04', date '2027-01-11')),
  array['New Year promise', 'Old friends'], 'their short names stay, because stories carry them as tags');
select is_empty(
  $$ select starts_on from loaded where prompt_en ~* '\m(he|she|his|her|him|hers)\M'
     and starts_on in (date '2027-01-04', date '2027-01-11') $$,
  'neither says he or she');

/* ---------- 4. What the hub shows ---------- */

-- The first week becomes this week, and the others step aside, so the test reads the same on every date.
update public.writing_prompts set deleted_at = now()
where deleted_at is null and starts_on <> date '2027-01-04';
update public.writing_prompts set starts_on = public.romania_today()
where deleted_at is null and prompt_kind = 'weekly';
select set_config('role', 'authenticated', true),
       set_config('request.jwt.claims',
         '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select ok(
  public.hub_writing_prompts('sv')::text like '%Det är den fjärde januari%',
  'a reader of the Swedish pages gets the week''s prompt in Swedish');
select ok(
  public.hub_writing_prompts('de')::text like '%Der gute Vorsatz%',
  'a reader of the German pages gets its short name in German');

select * from finish();
rollback;
