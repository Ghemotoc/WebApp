-- Database test for Privacy notice 1.5.1 (story S1-E11-10).
-- Covers: the version is there in ten languages, nobody accepts again and it counts already; every
-- language says a closed notice is kept until the browser's storage is cleared and no longer that it
-- goes when the tab closes; and every language has its line about what changed.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101722_s1_e11_10_privacy_1_5_1.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

create temporary table new_pages on commit drop as
  select versions.*
  from public.legal_document_versions as versions
  join public.legal_documents as documents on documents.id = versions.document_id
  where documents.slug = 'privacy' and versions.version_label = '1.5.1';

-- Step 1: ten languages, shown now, and nobody accepts anything again.
select is(
  (select count(distinct language)::integer from new_pages
   where not is_material and published_at <= now()),
  10, 'Privacy 1.5.1 is there in ten languages, shown now, and nobody accepts anything again');

-- Step 2: the new line about closed notices ends as the line about the hidden offer banner does.
create temporary table closed_lines (language text, ending text) on commit drop;
insert into closed_lines values
  ('en', 'Until you clear your browser’s storage.'),
  ('ro', 'Până golești memoria browserului.'),
  ('sv', 'Tills du rensar webbläsarens lagring.'),
  ('nb', 'Til du tømmer lagringen i nettleseren.'),
  ('da', 'Indtil du rydder din browsers lager.'),
  ('de', 'Bis du den Speicher deines Browsers leerst.'),
  ('fr', 'Jusqu’à ce que tu effaces le stockage de ton navigateur.'),
  ('es', 'Hasta que borras el almacenamiento de tu navegador.'),
  ('it', 'Finché non cancelli la memoria del browser.'),
  ('pt', 'Até você limpar o armazenamento do navegador.');
select is(
  (select string_agg(closed_lines.language, ', ') from closed_lines
   where not exists (
     select 1 from new_pages, regexp_split_to_table(new_pages.body_markdown, E'\n') as line
     where new_pages.language = closed_lines.language
       and starts_with(line, '- closed-notices')
       and right(line, length(closed_lines.ending)) = closed_lines.ending)),
  null, 'every language says a closed notice is kept until the storage is cleared');

-- Step 3: one line about closed notices in each language, so the old one can't stay beside the new.
select is(
  (select count(*)::integer from new_pages, regexp_split_to_table(new_pages.body_markdown, E'\n') as line
   where starts_with(line, '- closed-notices')),
  10, 'each language has one line about closed notices');

-- Step 4: the Legal centre has something to show beside the new version.
select is(
  (select count(*)::integer from new_pages where length(change_summary) > 20),
  10, 'every language has its line about what changed');

select * from finish();
rollback;
