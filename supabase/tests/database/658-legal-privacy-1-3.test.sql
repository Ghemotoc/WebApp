-- Database test for Privacy notice 1.3 (story S1-E14-21).
-- Covers: the version is current in English and Romanian and nobody accepts again; it names the
-- writing days, their purpose, the 400 days and the totals in both languages; and the sentence that
-- no longer holds is gone.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101405_s1_e14_21_privacy_1_3.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

create temporary table current_notice on commit drop as
  select versions.*
  from public.legal_document_versions as versions
  join public.legal_documents as documents on documents.id = versions.document_id
  where documents.slug = 'privacy' and versions.published_at = (
    select max(newer.published_at) from public.legal_document_versions as newer
    where newer.document_id = versions.document_id);

-- Step 1: the newest notice, in both languages.
select results_eq(
  $$ select language || ' ' || version_label from current_notice order by language $$,
  array['en 1.3', 'ro 1.3'],
  'Privacy notice 1.3 is current in English and Romanian');

-- Step 2: not an important change.
select is(
  (select bool_or(is_material) from current_notice), false,
  'the version is not material, so nobody accepts anything again');

-- Step 3: the new facts (GDPR art. 13). A missing phrase is listed by name when the test fails.
create temporary table expected_phrases (language text, phrase text) on commit drop;
insert into expected_phrases values
  ('en', 'Your writing days: how many words you add to your chapters each day.'),
  ('en', 'writers who add words to their chapters, and how many words they add together;'),
  ('en', 'only when at least five members wrote that month.'),
  ('en', 'We show you the days on which you wrote, and how far you are in your writing month.'),
  ('en', 'Your writing days: 400 days.'),
  ('ro', 'Zilele tale de scris: câte cuvinte adaugi în capitolele tale în fiecare zi.'),
  ('ro', 'scriitorii care adaugă cuvinte în capitolele lor și câte cuvinte adaugă împreună;'),
  ('ro', 'numai dacă în luna aceea au scris cel puțin cinci membri.'),
  ('ro', 'Îți arătăm zilele în care ai scris și cât ai înaintat în luna ta de scris.'),
  ('ro', 'Zilele tale de scris: 400 de zile.');
select is(
  (select string_agg(expected.phrase, ' | ')
   from expected_phrases as expected
   where not exists (
     select 1 from current_notice
     where current_notice.language = expected.language
       and position(expected.phrase in current_notice.body_markdown) > 0)),
  null,
  'the notice names the writing days, their use, the 400 days and the totals, in both languages');

-- Step 4: the old sentence that no list of days exists is gone.
select is(
  (select count(*)::int from current_notice
   where body_markdown like '%we never have a list of days%'
     or body_markdown like '%nu avem niciodată o listă a zilelor%'),
  0,
  'the notice no longer says that we never have a list of days');

select * from finish();
rollback;
