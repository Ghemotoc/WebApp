-- Database test for LEGAL-REGION-1 (Robert, 22 Dec 2026, 21:12 UTC card: Privacy notice 1.7,
-- "Approve as written").
-- Covers: Privacy 1.7 exists in English and Romanian and is not material; it says the province or
-- state is read from the connection in Canada and the United States and that the strictest ages of
-- the country apply when it can't be read.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101315_legal_privacy_1_7_state_or_province.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

-- Step 1: Privacy 1.7 is published in both languages and nobody accepts again.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.7'
     and versions.language in ('en', 'ro') and not versions.is_material),
  2,
  'Privacy notice 1.7 is published in English and Romanian and is not material');

-- Step 2: both languages say the province or state comes from the connection.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.7'
     and (versions.body_markdown like '%we read your province or state from your connection%'
       or versions.body_markdown like '%citim provincia sau statul din conexiunea ta%')),
  2,
  'Privacy notice 1.7 says the province or state is read from the connection');

-- Step 3: both languages say what happens when the province or state can't be read.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.7'
     and (versions.body_markdown like '%the strictest ages in that country apply%'
       or versions.body_markdown like '%se aplică cele mai stricte vârste din țara respectivă%')),
  2,
  'Privacy notice 1.7 says the strictest ages apply when the place is unknown');

select * from finish();
rollback;
