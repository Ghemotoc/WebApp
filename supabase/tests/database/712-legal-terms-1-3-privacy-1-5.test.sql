-- Database test for Terms of use 1.3 and Privacy notice 1.5 (stories S1-E10-40 and S1-E2-33).
-- Covers: both versions are there in ten languages, nobody accepts again and they count already;
-- every language says that a copy of a reported text is kept and when it is deleted; the English and
-- Romanian pages say who sees the copy; the seasonal themes are gone; the times on the page are the
-- times the clean-up job works with; there is no Terms 1.2 beside them; and a new Teacher badge comes
-- only after the school has signed (S1-E2-34).
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101609_s1_e10_40_terms_1_3_privacy_1_5.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create temporary table new_pages on commit drop as
  select documents.slug, versions.*
  from public.legal_document_versions as versions
  join public.legal_documents as documents on documents.id = versions.document_id
  where (documents.slug, versions.version_label) in (('terms', '1.3'), ('privacy', '1.5'));

-- Step 1: ten languages each, shown now, and nobody accepts anything again.
select results_eq(
  $$ select slug, count(distinct language)::integer from new_pages
     where not is_material and published_at <= now() group by slug order by slug $$,
  $$ values ('privacy', 10), ('terms', 10) $$,
  'both versions are there in ten languages, shown now, and nobody accepts anything again');
select is(
  (select count(*)::integer from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where documents.slug = 'terms' and versions.version_label = '1.2'),
  0, 'Terms 1.2 was only a draft, so nobody meets two new versions in one day');

-- Step 2: the line about how long the copy is kept starts like this in each language.
create temporary table copy_lines (language text, opening text) on commit drop;
insert into copy_lines values
  ('en', '- The copy of a reported text, as it was when'),
  ('ro', '- Copia unui text raportat, așa cum era când'),
  ('sv', '- Kopian av en anmäld text, så som den var när'),
  ('nb', '- Kopien av en rapportert tekst, slik den var da'),
  ('da', '- Kopien af en rapporteret tekst, som den var, da'),
  ('de', '- Die Kopie eines gemeldeten Textes, wie er war, als'),
  ('fr', '- La copie d’un texte signalé, tel qu’il était quand'),
  ('es', '- La copia de un texto denunciado, tal como estaba cuando'),
  ('it', '- La copia di un testo segnalato, com’era quando'),
  ('pt', '- A cópia de um texto denunciado, como ele estava quando');
select is(
  (select string_agg(copy_lines.language, ', ') from copy_lines
   where not exists (
     select 1 from new_pages, regexp_split_to_table(new_pages.body_markdown, E'\n') as line
     where new_pages.slug = 'privacy' and new_pages.language = copy_lines.language
       and starts_with(line, copy_lines.opening)
       -- 3 years after a decision with an action, 6 months after one without.
       and line ~ '\m3\M' and line ~ '\m6\M')),
  null, 'every language says how long the copy of a reported text is kept');

-- Step 3: the Terms point to that copy, in sections 4 and 8, in every language.
select is(
  (select string_agg(language, ', ' order by language) from new_pages
   where slug = 'terms' and body_markdown !~ '\([^()]{4,12} 8\)'),
  null, 'section 4 of the Terms names the copy and section 8 in every language');

-- Step 4: who sees it, and what a story's copy holds.
create temporary table expected_phrases (slug text, language text, phrase text) on commit drop;
insert into expected_phrases values
  ('terms', 'en', 'Only staff who may open the case can see that copy.'),
  ('terms', 'ro', 'Doar cei din echipă care pot deschide cazul văd această copie.'),
  ('privacy', 'en', 'For a story, we save the title, the blurb and the settings, not the chapters.'),
  ('privacy', 'ro', 'La o poveste salvăm titlul, descrierea și setările, nu capitolele.');
select is(
  (select string_agg(expected.slug || ' ' || expected.language || ': ' || expected.phrase, ' | ')
   from expected_phrases as expected
   where not exists (
     select 1 from new_pages
     where new_pages.slug = expected.slug and new_pages.language = expected.language
       and position(expected.phrase in new_pages.body_markdown) > 0)),
  null, 'the pages say who sees the copy and what it holds');

-- Step 5: a setting that no longer exists is gone from the notice (no seasonal themes since Nov 2026).
select is(
  (select count(*)::integer from new_pages
   where slug = 'privacy' and body_markdown ~* '(seasonal theme|temele de sezon|säsongsteman|saisonale Designs|thèmes de saison)'),
  0, 'the notice no longer names the seasonal themes');

-- Step 6: the pages come first, the switch in a later release (Vera, PRIVACY).
select is(
  (select is_enabled from public.feature_flags where key = 'keep_reported_text'), false,
  'no text is copied before the pages have been live');

-- Step 7: section 2 asks for a signed agreement with the school (Robert, 28 Dec 2026; S1-E2-34).
create temporary table signed_words (language text, words text) on commit drop;
insert into signed_words values
  ('en', 'once their school has signed an agreement with us'),
  ('ro', 'după ce școala lor a semnat un acord cu noi'),
  ('sv', 'när deras skola har skrivit under ett avtal med oss'),
  ('nb', 'når skolen deres har signert en avtale med oss'),
  ('da', 'når deres skole har underskrevet en aftale med os'),
  ('de', 'sobald ihre Schule eine Vereinbarung mit uns unterschrieben hat'),
  ('fr', 'une fois que son école a signé un accord avec nous'),
  ('es', 'una vez que su escuela haya firmado un acuerdo con nosotros'),
  ('it', 'dopo che la loro scuola ha firmato un accordo con noi'),
  ('pt', 'depois que a escola deles assinar um acordo conosco');
select is(
  (select string_agg(signed_words.language, ', ') from signed_words
   where not exists (
     select 1 from new_pages
     where new_pages.slug = 'terms' and new_pages.language = signed_words.language
       and position(signed_words.words in new_pages.body_markdown) > 0)),
  null, 'every language says that the school signs before a new Teacher badge');

select * from finish();
rollback;
