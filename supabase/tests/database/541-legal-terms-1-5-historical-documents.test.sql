-- Terms of use 1.5 (LEGAL-HISTDOC-1; Robert, 18 Dec 2026): section 16 says some classics are
-- historical documents we don't endorse, rated Adult, behind a confirmation and hidden where the law bans them.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101210_legal_terms_1_5_historical_documents.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;
select plan(3);

-- Step 1: the English terms 1.5 carry the historical documents paragraph.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'terms' and versions.version_label = 'early-1.5' and versions.language = 'en'
      and versions.body_markdown like '%Historical documents in the library%'
  ),
  'the English terms 1.5 explain historical documents in the library'
);

-- Step 2: the Romanian terms 1.5 carry the same paragraph.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'terms' and versions.version_label = 'early-1.5' and versions.language = 'ro'
      and versions.body_markdown like '%Documente istorice în bibliotecă%'
  ),
  'the Romanian terms 1.5 explain historical documents in the library'
);

-- Step 3: 1.5 is not an important change, so members don't accept the terms again.
select is(
  (select bool_or(versions.is_material) from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'terms' and versions.version_label = 'early-1.5'),
  false,
  'terms 1.5 is not an important change'
);

select * from finish();
rollback;
