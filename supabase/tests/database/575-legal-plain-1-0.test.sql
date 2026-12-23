-- Database test for LEGAL-PLAIN-1 (Robert, 22 Dec 2026, 22:27 UTC card: "Approve the new legal
-- wording as version 1.0, in Romanian and English").
-- Covers: version 1.0 is the newest of the terms, the guidelines and the accessibility statement;
-- nobody has to accept again; the older versions keep their text, language and go-live time and only their label changed
-- (1.4 became early-1.4), so consents still prove which text a member accepted.
-- Since LEGAL-ADULT-18 (Robert, 22 Dec 2026, 23:43 UTC card "Approve") the terms and guidelines say
-- that only members of 18 and over publish Adult stories; and no text says a company is being set up.
-- Who runs it: CI's database job. What it checks: the rows written by the migration
-- 20270205101324_legal_plain_1_0.sql.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- Step 1: the newest version of these documents is 1.0, in English and Romanian. The privacy notice
-- and Contact and company details went on (tests 594 and 615).
select results_eq(
  $$ select documents.slug || ' ' || versions.language || ' ' || versions.version_label
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where documents.slug not in ('privacy', 'contact') and versions.published_at = (
       select max(newer.published_at) from public.legal_document_versions as newer
       where newer.document_id = versions.document_id)
     order by documents.slug, versions.language $$,
  array['accessibility en 1.0', 'accessibility ro 1.0',
        'guidelines en 1.0', 'guidelines ro 1.0', 'terms en 1.0', 'terms ro 1.0'],
  'version 1.0 is current for the other three documents in English and Romanian');

-- Step 2: it isn't an important change, so nobody accepts again.
select is(
  (select count(*)::int from public.legal_document_versions
   where version_label = '1.0' and is_material),
  0,
  'version 1.0 is not material, so nobody accepts the documents again');
select is(
  (select count(*)::int from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where versions.version_label = '1.0'
     and versions.published_at = public.latest_material_legal_version(documents.id)),
  0,
  'the last version people had to accept is an older one, so earlier acceptances still count');

-- Step 3: no old text, language, importance or go-live time changed. The value is a fingerprint of
-- the 68 rows, worked out from the older migrations before the labels changed.
select is(
  (select md5(string_agg(
      documents.slug || '|' || replace(versions.version_label, 'early-', '') || '|'
        || versions.language || '|' || extract(epoch from versions.published_at)::bigint || '|'
        || versions.is_material || '|' || md5(versions.body_markdown),
      ',' order by documents.slug, versions.published_at, versions.language,
        versions.version_label collate "C"))
   from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where versions.version_label !~ '^[1-9][0-9]*[.][0-9]+$'),
  '91129109d2bf248825d60017352bea4a',
  'every older version keeps its text, language, importance and go-live time');

-- Step 4: the old labels are all renamed, none is lost.
select is(
  (select array_agg(distinct versions.version_label order by versions.version_label)
   from public.legal_document_versions as versions
   where versions.version_label like 'early-%'),
  array['early-1.0', 'early-1.1', 'early-1.2', 'early-1.3', 'early-1.4', 'early-1.5', 'early-1.6',
        'early-1.7'],
  'the December 2026 versions 1.0 to 1.7 are kept as early-1.0 to early-1.7');

-- Step 5: the two lines approved after the first card are in, in both languages.
select is(
  (select count(*)::int from public.legal_document_versions as versions
   where versions.version_label = '1.0'
     and versions.body_markdown ~ '(only members of 18 and over can read or publish Adult stories|doar membrii de la 18 ani în sus pot citi sau publica povești pentru Adulți|Who can read and publish it: 18 and over|Cine o poate citi și publica: 18 ani și peste)'),
  4,
  'the terms and the guidelines say only members of 18 and over publish Adult stories');
select is(
  (select count(*)::int from public.legal_document_versions as versions
   where versions.version_label = '1.0'
     and versions.body_markdown ~* '(company (is )?being set up|se înființează)'),
  0,
  'no text of version 1.0 says a company is being set up');

select * from finish();
rollback;
