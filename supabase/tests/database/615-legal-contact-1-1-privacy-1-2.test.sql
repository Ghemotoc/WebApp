-- Database test for Contact and company details 1.1, Privacy notice 1.2 and the Help page
-- "Writers' rights" (stories S1-E14-11, S1-E14-14 and S1-E14-15).
-- Covers: Contact 1.1 is current and Privacy 1.2 is kept (1.3 followed, test 658), in English and
-- Romanian, and nobody accepts again; the notice
-- names each new use of data before it starts; authorities may write in Swedish; and Help says what
-- stays when an account is deleted and that nobody trains AI with the work.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101345_s1_e14_11_contact_1_1_privacy_1_2.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- Step 1: both versions are there in both languages, and Contact 1.1 is the newest Contact.
select results_eq(
  $$ select documents.slug || ' ' || versions.language || ' ' || versions.version_label
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where (documents.slug, versions.version_label) = ('privacy', '1.2')
       or (documents.slug = 'contact' and versions.published_at = (
         select max(newer.published_at) from public.legal_document_versions as newer
         where newer.document_id = versions.document_id))
     order by documents.slug, versions.language $$,
  array['contact en 1.1', 'contact ro 1.1', 'privacy en 1.2', 'privacy ro 1.2'],
  'Contact 1.1 is current and Privacy notice 1.2 is kept, in English and Romanian');

-- Step 2: neither is an important change.
select is(
  (select count(*)::int from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where versions.is_material
     and (documents.slug, versions.version_label) in (('contact', '1.1'), ('privacy', '1.2'))),
  0,
  'neither version is material, so nobody accepts anything again');

-- Step 3: each new use of data is named, once in each language (GDPR art. 13). A missing phrase is
-- listed by name when the test fails.
create temporary table expected_phrases (language text, phrase text) on commit drop;
insert into expected_phrases values
  ('en', 'IP addresses for the police.'),
  ('en', 'we keep these IP addresses, full and scrambled, for 12 months.'),
  ('en', 'If we don’t know it, we use the main time zone of your country.'),
  ('en', 'We also ask for proof of age if you tell us that your date of birth is wrong'),
  ('en', 'we email you first and wait at least 7 days after that email.'),
  ('en', 'published works, chapters and comments;'),
  ('ro', 'Adrese IP pentru poliție.'),
  ('ro', 'păstrăm aceste adrese IP, complete și amestecate, timp de 12 luni.'),
  ('ro', 'Dacă nu îl știm, folosim fusul orar principal al țării tale.'),
  ('ro', 'Îți cerem o dovadă a vârstei și dacă ne spui că data nașterii e greșită'),
  ('ro', 'îți trimitem întâi un email și așteptăm cel puțin 7 zile după el.'),
  ('ro', 'operele și capitolele publicate și comentariile;');
select is(
  (select string_agg(expected.phrase, ' | ')
   from expected_phrases as expected
   where not exists (
     select 1 from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where documents.slug = 'privacy' and versions.version_label = '1.2'
       and versions.language = expected.language
       and position(expected.phrase in versions.body_markdown) > 0)),
  null,
  'Privacy notice 1.2 names every new use of data in both languages');

-- Step 4: Swedish for authorities and removal orders, in the short and the full version of each of
-- the two sections (DSA art. 11(3)); members are still answered in Romanian and English.
select is(
  (select array_agg(versions.language || ' ' || (
      select count(*) from regexp_matches(versions.body_markdown,
        'Languages: Romanian, English and Swedish\.|Limbi: română, engleză și suedeză\.', 'g'))
    order by versions.language)
   from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where documents.slug = 'contact' and versions.version_label = '1.1'),
  array['en 4', 'ro 4'],
  'authorities can write in Swedish too');
select is(
  (select array_agg(versions.language order by versions.language)
   from public.legal_document_versions as versions
   join public.legal_documents as documents on documents.id = versions.document_id
   where documents.slug = 'contact' and versions.version_label = '1.1'
     and versions.body_markdown ~ 'Languages: Romanian and English\.|Limbi: română și engleză\.'),
  array['en', 'ro'],
  'members are still answered in Romanian and English');

-- Step 5: Help says what stays after an account is deleted.
select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'writers-rights'
     and (live.content ->> 'body' like '%Forum posts stay under “Deleted account”, so delete those first%'
       or live.content ->> 'body' like '%Postările din forum rămân sub numele „Cont șters”, așa că șterge-le mai întâi%')),
  array['en', 'ro'],
  'Help says that forum posts stay when an account is deleted');

-- Step 6: Help says that nobody trains AI with the work (Terms, section 4).
select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'writers-rights'
     and (live.content ->> 'body' like '%We don''t use it to train AI, and we don''t let anyone else do it. If we ever want to%'
       or live.content ->> 'body' like '%Nu o folosim ca să antrenăm AI și nu lăsăm pe nimeni altcineva să o facă. Dacă vom vrea%')),
  array['en', 'ro'],
  'Help says that nobody trains AI with the work');

-- Step 7: the page still passes the checks Publish runs.
select is(
  (select array_agg(live.language_code order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'writers-rights'
     and cardinality(public.cms_content_problems(live)) > 0),
  null,
  'the page still passes the checks Publish runs');

select * from finish();
rollback;
