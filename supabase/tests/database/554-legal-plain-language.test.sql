-- Database test for LEGAL-PLAIN-1 (Robert, 18 Dec 2026, 20:57 UTC card: "Approve legal wording
-- fixes: Terms 1.6, Privacy 1.5, Guidelines 1.3 and 5 FAQ answers").
-- Covers: Apple leaves the sign-in lists (Terms 1.6, Privacy 1.5, Accessibility 0.4); the three new legal versions exist in English and Romanian, none of them asks members
-- to accept again (not material), Terms 1.6 no longer says sign-up is closed in the UK, Australia
-- and Brazil (the age check is live there), and the five FAQ answers read as full sentences.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101251_legal_terms_1_6_plain_language.sql to 20270205101255_legal_accessibility_0_4_no_apple.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- Step 1: Terms 1.6, Privacy 1.5 and Guidelines 1.3 are published in both languages.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where (documents.slug, versions.version_label) in (('terms', 'early-1.6'), ('privacy', 'early-1.5'), ('guidelines', 'early-1.3'))
     and versions.language in ('en', 'ro')),
  6,
  'Terms 1.6, Privacy 1.5 and Guidelines 1.3 are published in English and Romanian');

-- Step 2: none of them is material, so members don't accept again.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where (documents.slug, versions.version_label) in (('terms', 'early-1.6'), ('privacy', 'early-1.5'), ('guidelines', 'early-1.3'))
     and versions.is_material),
  0,
  'the plain-language versions are not material, so nobody accepts the terms again');

-- Step 3: Terms 1.6 drop the stale "you can't join from these countries" line in both languages.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'terms' and versions.version_label = 'early-1.6'
     and (versions.body_markdown like '%can’t join from these countries%'
       or versions.body_markdown like '%nu te poți înscrie din aceste țări%')),
  0,
  'Terms 1.6 no longer say sign-up is closed in the UK, Australia and Brazil');

-- Step 4: Apple is out of every sign-in list until Apple sign-in is live (social_login_apple is off;
-- Robert, 18 Dec 2026, 21:00 UTC card), in Terms 1.6, Privacy 1.5 and Accessibility 0.4.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where (documents.slug, versions.version_label) in (('terms', 'early-1.6'), ('privacy', 'early-1.5'), ('accessibility', '0.4'))
     and (versions.body_markdown like '%Google, Apple%' or versions.body_markdown like '%Apple, Microsoft%')),
  0,
  'no new legal version lists Apple among the sign-in services');

-- Step 5: the accessibility statement 0.4 names the live services in both languages.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'accessibility' and versions.version_label = '0.4' and not versions.is_material
     and (versions.body_markdown like '%Google, Microsoft or Discord%'
       or versions.body_markdown like '%Google, Microsoft sau Discord%')),
  2,
  'the accessibility statement 0.4 names Google, Microsoft and Discord in English and Romanian');

-- Step 6: a visitor reads the full-sentence answer to "How do you check age?".
set local role anon;
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'age-check'),
  'You give your full date of birth when you join. A false date closes the account. The UK, Australia and Brazil add an age check.',
  'the answer to "How do you check age?" is a full sentence');

-- Step 7: the Romanian answer about ads says there are none now.
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'ro') as live
   where live.entry_key = 'how-do-ads-work' and live.language_code = 'ro'),
  'Acum nu sunt reclame. Dacă revin, nu vor fi niciodată personalizate și nu vor apărea niciodată într-o poveste sau la clasă.',
  'the Romanian answer about ads says there are none now');
reset role;

select * from finish();
rollback;
