-- Terms and Privacy notice 1.4 (LEGAL-1-4; Robert, 15 Dec 2026, 06:50 UTC): the Terms say plainly
-- that story text is closed to AI and never used to train it, while story front pages and adult
-- profiles are open to search engines and AI tools; the Privacy notice says the same for profiles.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101145_legal_1_4_terms_privacy_ai_front_pages.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;
select plan(4);

-- Step 1: the English Terms 1.4 keep the no-training promise for story text.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'terms' and versions.version_label = 'early-1.4' and versions.language = 'en'
      and versions.body_markdown like '%is closed to every AI crawler we know and is never used to train AI%'
  ),
  'the English Terms 1.4 say story text is closed to AI crawlers and never used to train AI'
);

-- Step 2: the English Terms 1.4 say what is open: front pages and adult profiles.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'terms' and versions.version_label = 'early-1.4' and versions.language = 'en'
      and versions.body_markdown like '%adult members'' profiles are open to search engines and AI tools%'
  ),
  'the English Terms 1.4 say story front pages and adult profiles are open to search engines and AI tools'
);

-- Step 3: the Romanian Terms 1.4 say the same.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'terms' and versions.version_label = 'early-1.4' and versions.language = 'ro'
      and versions.body_markdown like '%profilurile membrilor adulți sunt deschise motoarelor de căutare și instrumentelor de IA%'
  ),
  'the Romanian Terms 1.4 say story front pages and adult profiles are open to search engines and AI tools'
);

-- Step 4: the English Privacy notice 1.4 names search engines and AI tools for adult profiles.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'privacy' and versions.version_label = 'early-1.4' and versions.language = 'en'
      and versions.body_markdown like '%the profiles of members 18 and over are open to search engines%'
  ),
  'the English Privacy notice 1.4 says adult profiles are open to search engines and AI tools'
);

select * from finish();
rollback;
