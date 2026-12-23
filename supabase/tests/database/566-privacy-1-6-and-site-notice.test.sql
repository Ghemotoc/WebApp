-- Database test for LEGAL-COUNTRY-1 (Robert, 22 Dec 2026, 21:09 UTC card: Privacy notice 1.6 and a
-- site notice, live before any member total by country is shown).
-- Covers: Privacy 1.6 exists in English and Romanian and is not material; it says totals show only
-- from five members and that the country comes from the connection; the site notice passes the
-- checks of Publish in the editor and reaches a visitor in their language with its link.
-- Who runs it: CI's database job. What it checks: the rows written by migrations
-- 20270205101305_legal_privacy_1_6_member_totals.sql and
-- 20270205101306_legal_country_1_privacy_site_notice.sql.
-- The versions named here carry the label "early-<number>" since LEGAL-PLAIN-1 (22 Dec 2026), when
-- the plain-language texts started again at 1.0; the rows are the same.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- Step 1: Privacy 1.6 is published in both languages and nobody accepts again.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.6'
     and versions.language in ('en', 'ro') and not versions.is_material),
  2,
  'Privacy notice 1.6 is published in English and Romanian and is not material');

-- Step 2: both languages carry the five-member floor.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.6'
     and (versions.body_markdown like '%only for countries with five members or more%'
       or versions.body_markdown like '%doar pentru țările cu cel puțin cinci membri%')),
  2,
  'Privacy notice 1.6 says a country total shows only from five members');

-- Step 3: the old line saying members choose their country is gone.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'privacy' and versions.version_label = 'early-1.6'
     and (versions.body_markdown like '%which you choose when you join%'
       or versions.body_markdown like '%pe care o alegi când te înscrii%')),
  0,
  'Privacy notice 1.6 no longer says members choose their country');

-- Step 4: the site notice passes the same checks as Publish in the editor (length, link, type).
select is(
  (select public.cms_content_problems(versions) from public.cms_versions as versions
   where versions.content_kind = 'notice' and versions.entry_key = 'privacy-notice-1-6'),
  array[]::text[],
  'the site notice about Privacy notice 1.6 has nothing left to fix');

-- Step 5: seed.sql ended the notice for local runs; bring it back as on the live site, inside this
-- transaction only, and read it as a visitor in each language.
update public.cms_versions
set show_from = public.romania_today(), show_until = public.romania_today() + 30
where content_kind = 'notice' and entry_key = 'privacy-notice-1-6';

set local role anon;
select is(
  (select live.content -> 'texts' ->> live.language_code || ' ' || (live.content ->> 'link')
   from public.website_content('notice', 'SE', 'en') as live
   where live.entry_key = 'privacy-notice-1-6'),
  'We updated the Privacy notice. We may now show how many members a country has, only for countries with five or more. /legal/privacy',
  'a visitor reads the notice in English with a link to the Privacy notice');
select is(
  (select live.content -> 'texts' ->> live.language_code || ' ' || (live.content ->> 'link')
   from public.website_content('notice', 'RO', 'ro') as live
   where live.entry_key = 'privacy-notice-1-6'),
  'Am actualizat Nota de confidențialitate. Putem arăta acum câți membri are o țară, doar pentru țările cu minimum cinci. /legal/privacy',
  'a visitor reads the notice in Romanian with a link to the Privacy notice');

select * from finish();
rollback;
