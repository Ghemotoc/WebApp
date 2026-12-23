-- Database test for LEGAL-PRIVACY-1-1 (Robert, 22 Dec 2026, 23:44 UTC card: "Approve, keep messages
-- 3 years").
-- Covers: Privacy notice 1.1 is the current one in English and Romanian and nobody accepts again; it
-- names the facts that were missing; the site keeps reported messages for as long as the notice
-- says; and the Help page "Join as a teenager" says a parent or guardian can send their own ID.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101328_legal_privacy_1_1.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- Step 1: version 1.1 is the newest privacy notice in both languages.
select results_eq(
  $$ select versions.language || ' ' || versions.version_label
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where documents.slug = 'privacy' and versions.published_at = (
       select max(newer.published_at) from public.legal_document_versions as newer
       where newer.document_id = versions.document_id)
     order by versions.language $$,
  array['en 1.1', 'ro 1.1'],
  'Privacy notice 1.1 is current in English and Romanian');

-- Step 2: it isn't an important change.
select is(
  (select count(*)::int from public.legal_document_versions
   where version_label = '1.1' and is_material),
  0,
  'version 1.1 is not material, so nobody accepts the notice again');

-- Step 3: the facts the older text left out, one phrase each (GDPR art. 13).
select is(
  (select array_agg(expected.language || ': ' || expected.phrase order by expected.language, expected.phrase)
   from (values
     ('en', 'Supabase, which runs our sign-in, also keeps the full address of each sign-in'),
     ('en', 'They send their own ID and your birth certificate.'),
     ('en', 'Google Workspace (our email inbox).'),
     ('en', 'Accounts closed by a ban.'),
     ('en', 'Our contract is with Didit Identity, Inc., a company in the United States.'),
     ('en', 'Reported private messages, with up to 20 messages before each one: 3 years after we decide'),
     ('ro', 'Supabase, care se ocupă de conectare, păstrează și adresa completă a fiecărei conectări'),
     ('ro', 'El trimite actul lui de identitate și certificatul tău de naștere.'),
     ('ro', 'Google Workspace (căsuța noastră de email).'),
     ('ro', 'Conturi închise printr-o interdicție.'),
     ('ro', 'Contractul nostru este cu Didit Identity, Inc., o companie din Statele Unite.'),
     ('ro', 'Mesajele private raportate, cu cel mult 20 de mesaje dinaintea fiecăruia: 3 ani după ce luăm decizia')
   ) as expected (language, phrase)
   where not exists (
     select 1 from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where documents.slug = 'privacy' and versions.version_label = '1.1'
       and versions.language = expected.language
       and position(expected.phrase in versions.body_markdown) > 0)),
  null,
  'the notice names the facts the older text left out, in both languages');

-- Step 4: the clean-up keeps reported messages for the same 3 years.
select is(
  public.setting_value('reported_messages_keep_days'),
  '1095'::jsonb,
  'reported messages are kept 3 years after the decision, as the notice says');

-- Step 5: the Help page has the sentence that waited for this notice, once in each language.
select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'join-as-a-teenager'
     and (live.content ->> 'body' like '%nothing covered. No ID? A parent or guardian can send theirs with the birth certificate.%'
       or live.content ->> 'body' like '%fără nimic acoperit. Nu ai act? Un părinte sau tutore îl poate trimite pe al lui, cu certificatul de naștere.%')),
  array['en', 'ro'],
  'Join as a teenager says a parent or guardian can send their own ID');

select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'join-as-a-teenager'
     and cardinality(public.cms_content_problems(live)) > 0),
  null,
  'the page still passes the checks Publish runs');

select * from finish();
rollback;
