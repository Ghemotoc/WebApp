-- Database test for Terms of use 1.1 and Privacy notice 1.4 (1.3 and 1.5 since S1-E10-40, and Privacy 1.5.1 since S1-E11-10, which keep every line checked here), Community guidelines 1.1, Accessibility
-- statement 1.1 and Contact and company details 1.2 (story S1-E14-12).
-- Covers: the five versions are current in English and Romanian and nobody accepts again; the pages
-- say how long a ban lasts, that a banned person gets a copy of their data and when their content is
-- deleted, and that a machine may translate a report for the moderators; every number is the same in
-- the terms and the notice; and the old lines (a ban without an end, names the report form does not
-- have) are gone. The Help page "Writers' rights" says the same about the machine.
-- Who runs it: CI's database job. What it checks: the rows written by migration
-- 20270205101443_s1_e14_12_terms_1_1_privacy_1_4.sql and the switch turned on by
-- 20270205101444_s1_e14_12_banned_account_rights_on.sql. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The newest version of every legal document, which is what the Legal centre shows.
create temporary table current_pages on commit drop as
  select documents.slug, versions.*
  from public.legal_document_versions as versions
  join public.legal_documents as documents on documents.id = versions.document_id
  where versions.published_at = (
    select max(newer.published_at) from public.legal_document_versions as newer
    where newer.document_id = versions.document_id);

-- Step 1: the five pages went on together, in both languages.
select results_eq(
  $$ select slug || ' ' || language || ' ' || version_label from current_pages
     where language in ('en', 'ro') order by slug, language $$,
  array['accessibility en 1.1', 'accessibility ro 1.1', 'contact en 1.3', 'contact ro 1.3',
        'guidelines en 1.2', 'guidelines ro 1.2', 'privacy en 1.5.1', 'privacy ro 1.5.1',
        'terms en 1.4', 'terms ro 1.4'],
  'the five new versions are current in English and Romanian');

-- Step 2: no important change.
select is(
  (select bool_or(is_material) from current_pages), false,
  'no version is material, so nobody accepts anything again');

-- Step 3: the promises to a banned person, and the corrected names. A missing phrase is listed by
-- name when the test fails.
create temporary table expected_phrases (slug text, language text, phrase text) on commit drop;
insert into expected_phrases values
  ('terms', 'en', 'A ban lasts 3 years.'),
  ('terms', 'en', 'When we close your account, we email you a link to a copy of your data'),
  ('terms', 'en', 'We delete the stories and everything else in the closed account 12 months after the ban.'),
  ('terms', 'en', '“Because you read” suggests stories based on the ones you finished.'),
  ('terms', 'en', 'Choose “Copied from a published work”'),
  ('terms', 'en', 'a machine may translate it for them, only so that they can decide on the report.'),
  ('terms', 'ro', 'O interdicție durează 3 ani.'),
  ('terms', 'ro', 'Când îți închidem contul, îți trimitem pe email un link către o copie a datelor tale'),
  ('terms', 'ro', 'Ștergem poveștile și tot ce mai este în contul închis la 12 luni după interdicție.'),
  ('terms', 'ro', 'Alege „Copiat dintr-o lucrare publicată”'),
  ('privacy', 'en', 'We delete your stories, comments, forum posts, messages and profile 12 months after the ban.'),
  ('privacy', 'en', 'The ban, the case about it and the scrambled email address: 3 years after the ban'),
  ('privacy', 'en', 'delete them within one month of your request.'),
  ('privacy', 'en', 'Cloudflare Workers AI (translating reports).'),
  ('privacy', 'en', 'For the search, we never send chapter text'),
  ('privacy', 'ro', 'Îți ștergem poveștile, comentariile, postările de pe forum, mesajele și profilul la 12 luni după interdicție.'),
  ('privacy', 'ro', 'le ștergem în cel mult o lună de la cererea ta.'),
  ('terms', 'ro', 'doar ca să poată decide asupra raportării.'),
  ('privacy', 'ro', 'Cloudflare Workers AI (traducerea raportărilor).'),
  ('guidelines', 'en', 'You may not open another one while the ban lasts.'),
  ('contact', 'en', 'choose “Removal order from an authority”'),
  ('accessibility', 'en', 'Digitaliseringsmyndigheten'),
  ('accessibility', 'ro', 'Digitaliseringsmyndigheten');
select is(
  (select string_agg(expected.slug || ' ' || expected.language || ': ' || expected.phrase, ' | ')
   from expected_phrases as expected
   where not exists (
     select 1 from current_pages
     where current_pages.slug = expected.slug and current_pages.language = expected.language
       and position(expected.phrase in current_pages.body_markdown) > 0)),
  null,
  'the pages say how long a ban lasts, when the content goes and that a machine may translate a report');

-- Step 4: the lines that no longer hold are gone.
select is(
  (select string_agg(slug || ' ' || language, ', ') from current_pages
   where body_markdown ~ '(“My rights”|„Drepturile mele”|I’m a competent authority|while the ban stands|cât timp interdicția este în vigoare|even if you ask us to delete it)'),
  null,
  'no page keeps a ban without an end or a name that the report form does not have');

-- Step 5: American spelling on every English page (Robert, 23 Dec 2026).
select is(
  (select string_agg(distinct slug || ': ' || found.word[1], ', ')
   from current_pages,
     regexp_matches(body_markdown, '\m(licence|colour|labelled|personalise|sexualise|recognise|organise|analyse|favourable)', 'gi')
       as found (word)
   where language = 'en'),
  null,
  'the English pages use American spelling');

-- Step 6: the switch behind these promises is on, and nothing is deleted yet.
select is(
  (select is_enabled from public.feature_flags where key = 'banned_account_rights'), true,
  'the rights of a banned person are on, with the pages that promise them');
select is(
  (select value #>> '{}' from public.settings where key = 'banned_content_deletion'), 'count_only',
  'the nightly job only counts, until the founder has seen the number');

-- Step 7: the Help page about writers' rights names the same exception.
select is(
  (select count(*)::integer from public.website_content('help_page', null, 'en') as page
   where page.entry_key = 'writers-rights' and page.content ->> 'body' like '%a machine may translate it for them, only to decide on the report.%')
  + (select count(*)::integer from public.website_content('help_page', null, 'ro') as page
   where page.entry_key = 'writers-rights' and page.content ->> 'body' like '%textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării.%'),
  2, 'Help says in both languages when a machine may translate a story');

select * from finish();
rollback;
