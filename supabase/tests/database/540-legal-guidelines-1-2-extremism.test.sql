-- Community guidelines 1.2 (LEGAL-EXTREMISM-1; Robert, 18 Dec 2026): no extremism for its own sake
-- and no encouraging hate or hate crime, from any side; political ideas of every kind are welcome
-- when discussed, criticised or shown in a story.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101205_legal_guidelines_1_2_extremism.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;
select plan(4);

-- Step 1: the English guidelines 1.2 carry the new rule.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'guidelines' and versions.version_label = 'early-1.2' and versions.language = 'en'
      and versions.body_markdown like '%promotes extremism for its own sake, from any side%'
  ),
  'the English guidelines 1.2 forbid extremism for its own sake, from any side'
);

-- Step 2: the English guidelines 1.2 welcome political ideas of every kind.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'guidelines' and versions.version_label = 'early-1.2' and versions.language = 'en'
      and versions.body_markdown like '%Political ideas of every kind are welcome too.%'
  ),
  'the English guidelines 1.2 welcome political ideas of every kind'
);

-- Step 3: the Romanian guidelines 1.2 carry the same rule.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'guidelines' and versions.version_label = 'early-1.2' and versions.language = 'ro'
      and versions.body_markdown like '%promovează extremismul de dragul extremismului, din orice parte%'
  ),
  'the Romanian guidelines 1.2 forbid extremism for its own sake, from any side'
);

-- Step 4: 1.2 is not an important change, so members don't accept the guidelines again.
select is(
  (select bool_or(versions.is_material) from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'guidelines' and versions.version_label = 'early-1.2'),
  false,
  'guidelines 1.2 is not an important change'
);

select * from finish();
rollback;
