-- Database test: the website's questions and pages say only what the legal pages say
-- (bundle FAQ-LEGAL-1; Robert, 4 Dec 2026).
-- Covers: the eleven questions (eight since FAQ-LEGAL-1, two more since OFFER-1, and "What is
-- {{productName}}?" first since S1-E11-85, 23 Dec 2026) are live in the
-- approved order in English and Romanian, with the
-- new AI question marked as legal wording; "Can readers support writers?" is taken down; "Is it
-- free?" has a version from 1 Feb 2027 without the offer line (OFFER-1: the offer runs to 31 Jan 2027); and the stale-phrase guard:
-- no live website copy (home page, questions, help pages, landing pages such as About us) brings
-- back a promise the legal pages dropped (Yoti, the waiting list, invitation-only joining, sponsors
-- paying for the site, AI crawlers "blocked"). content/legal/promises.json lists those promises.
-- The "Who can join?" answer names no fixed age since AGEFREE-1 (Robert, 10 Dec 2026), and since
-- OFFER-1 follows Terms 1.0 (under-18s join on their date of birth). LANDING-FIX-1a (Robert, 14 Dec
-- 2026, 09:15 UTC) halved the answers; the UK, Australia and Brazil now "add an age check", since
-- DIDIT-LIVE opened sign-up there. LEGAL-PLAIN-1 (Robert, 18 Dec 2026) made them full sentences.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- 1. A visitor reads the eleven questions in the approved order, in both languages (S1-E11-85).
set local role anon;
select is(
  (select array_agg(live.entry_key order by (live.content ->> 'position')::integer)
   from public.website_content('question', 'RO', 'en') as live),
  array['what-is-the-site', 'is-it-free', 'who-owns-my-story', 'ai-training', 'who-can-join', 'age-check',
        'keeping-safe', 'how-do-ads-work', 'class-space', 'read-without-account', 'pro-and-premium'],
  'a visitor reads the eleven questions in the approved order in English (S1-E11-85 adds the first)');
select is(
  (select count(*)::integer from public.website_content('question', 'RO', 'ro') as live
   where live.language_code = 'ro'),
  11, 'the eleven questions are live in Romanian too');
select is(
  (select live.content ->> 'isLegal' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'ai-training'),
  'true', 'the AI question is marked as legal wording, so the editor reminds staff');
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'who-can-join'),
  'Anyone old enough in their country can join, and the age differs by country. Some younger members also need a parent or guardian to agree. The UK, Australia and Brazil add an age check.',
  'the answer to "Who can join?" matches the Terms: the age depends on the country (OFFER-1, halved in LANDING-FIX-1a, full sentences in LEGAL-PLAIN-1, the parent line in HELP-FIX-1)');
select ok(
  (select live.content ->> 'answer' like 'You give your full date of birth when you join.%'
     and live.content ->> 'answer' not like '%year of birth%'
   from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'age-check'),
  'the answer to "How do you check age?" asks for the full date of birth, as Terms 1.0 do (OFFER-1)');
reset role;

-- 2. The supporter question is gone and the offer line ends on 1 Feb 2027 (OFFER-1).
select is(
  (select count(*)::integer from public.cms_live_versions('question') as live
   where live.entry_key = 'supporting-writers'),
  0, '"Can readers support writers?" is taken down');
select is(
  (select count(*)::integer from public.cms_versions as versions
   where versions.content_kind = 'question' and versions.entry_key = 'is-it-free'
     and versions.status = 'published' and versions.show_from = date '2027-02-01'
     and versions.content ->> 'answer' not like '%31 January%'
     and versions.content ->> 'answer' not like '%31 ianuarie%'
     and versions.content ->> 'answer' like '%Premium%'),
  10, '"Is it free?" has a version in each of the ten languages from 1 Feb 2027 without the offer line, keeping the Premium line (English and Romanian since OFFER-1, the other eight since S1-E2-33)');

-- 3. The stale-phrase guard: no live website copy makes a promise the legal pages dropped.
select is(
  (select array_agg(distinct found.place order by found.place)
   from (
     select live.content_kind || ':' || live.entry_key || ':' || coalesce(live.language_code, '-') as place,
       live.content::text as words
     from public.cms_live_versions('home_page') as live
     union all
     select 'question:' || live.entry_key || ':' || live.language_code, live.content::text
     from public.cms_live_versions('question') as live
     union all
     select 'help_page:' || live.entry_key || ':' || live.language_code, live.content::text
     from public.cms_live_versions('help_page') as live
     union all
     select 'landing_page:' || pages.slug, (public.landing_page_live_version(pages.id)).content::text
     from public.landing_pages as pages
   ) as found
   where found.words ~* '(yoti|waiting list|lista de așteptare|people with an invitation|who have an invitation|by invitation only|cei care au o invitație|doar cu invitație|sponsors and [^.]*pay for|sponsors pay|plătit de sponsori|block(s|ed)? ai crawlers|ai crawlers (are )?blocked|blocăm roboții)'),
  null::text[], 'no live website copy mentions Yoti, the waiting list, invitation-only joining, sponsors paying or blocked AI crawlers');

select * from finish();
rollback;
