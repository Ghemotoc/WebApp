-- Database test for Terms of use 1.4, Community guidelines 1.2 and Contact 1.3 (S1-E14-24, S1-E14-23,
-- S1-E14-25).
-- Covers: the three versions are there in ten languages, nobody accepts again and they count already;
-- each has its line about what changed in its own language; the Terms name the simple checks and the
-- apps; the guidelines have one new paragraph before the one on pictures; the Contact page no longer
-- says that somebody is always on call and keeps the one hour; nothing else on the pages changed.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101700_s1_e14_24_terms_1_4_guidelines_1_2_contact_1_3.sql. Personas: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- Each new page beside the version it replaces.
create temporary table new_pages on commit drop as
  select documents.slug, newer.language, newer.is_material, newer.published_at, newer.change_summary,
    newer.body_markdown as new_body, older.body_markdown as old_body
  from (values ('terms', '1.3', '1.4'), ('guidelines', '1.1', '1.2'), ('contact', '1.2', '1.3'))
    as steps (slug, old_label, new_label)
  join public.legal_documents as documents on documents.slug = steps.slug
  join public.legal_document_versions as newer
    on newer.document_id = documents.id and newer.version_label = steps.new_label
  join public.legal_document_versions as older
    on older.document_id = documents.id and older.version_label = steps.old_label
   and older.language = newer.language;

-- The paragraphs that are only in the new page, and those that are only in the old one.
create temporary table added_lines on commit drop as
  select slug, language, line from new_pages, regexp_split_to_table(new_body, E'\n') as line
  except select slug, language, line from new_pages, regexp_split_to_table(old_body, E'\n') as line;
create temporary table removed_lines on commit drop as
  select slug, language, line from new_pages, regexp_split_to_table(old_body, E'\n') as line
  except select slug, language, line from new_pages, regexp_split_to_table(new_body, E'\n') as line;

-- Step 1: ten languages each, shown now, and nobody accepts anything again.
select results_eq(
  $$ select slug, count(distinct language)::integer from new_pages
     where not is_material and published_at <= now() group by slug order by slug $$,
  $$ values ('contact', 10), ('guidelines', 10), ('terms', 10) $$,
  'the three versions are there in ten languages, shown now, and nobody accepts anything again');
select is(
  (select count(distinct change_summary)::integer from new_pages), 30,
  'each page has its own line about what changed in each language');

-- Step 2: only the paragraphs that LEGAL changed are different.
select results_eq(
  $$ select slug, count(*)::integer from added_lines group by slug order by slug $$,
  $$ values ('contact', 10), ('guidelines', 10), ('terms', 20) $$,
  'two paragraphs of the Terms and one of each other page are new, in each language');
select results_eq(
  $$ select slug, count(*)::integer from removed_lines group by slug order by slug $$,
  $$ values ('contact', 10), ('terms', 20) $$,
  'the guidelines lose nothing, and the old paragraphs of the other two pages are gone');

-- Step 3: what the pages say now.
select is(
  (select count(*)::integer from new_pages where slug = 'terms' and language = 'en'
     and position('We don’t scan published writing automatically. A few simple checks run' in new_body) > 0
     and position('Our apps, once they exist, don’t show Adult works.' in new_body) > 0
     and position('We don’t scan your writing automatically' in new_body) = 0),
  1, 'the Terms name the simple checks and say that the apps don''t show Adult works');
select is(
  (select count(*)::integer from new_pages where slug = 'guidelines' and language in ('en', 'ro')
     and new_body ~ E'\n\n(Old classics|Clasicii vechi)\\. [^\n]+\n\n(Pictures|Imagini)\\. '),
  2, 'the paragraph on old classics stands right before the one on pictures');
select is(
  (select count(*)::integer from new_pages where slug = 'contact'
     and new_body ~* '(on call|de serviciu|jour för|alltid vakt|på vagt|Bereitschaft|astreinte|de guardia|di turno|plantão)'),
  0, 'the Contact page promises in no language that somebody is always on call');
select is(
  (select count(*)::integer from new_pages where slug = 'contact' and language = 'en'
     and position('We remove the content within one hour of receiving a removal order' in new_body) > 0),
  1, 'the one hour stays');

select * from finish();
rollback;
