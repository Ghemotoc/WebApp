-- Database test: the website's questions and pages say only what the legal pages say
-- (bundle FAQ-LEGAL-1; Robert, 4 Dec 2026).
-- Covers: the eight questions are live in the approved order in English and Romanian, with the
-- new AI question marked as legal wording; "Can readers support writers?" is taken down; "Is it
-- free?" has a version from 1 Feb 2027 without the offer line (OFFER-1: the offer runs to 31 Jan 2027); and the stale-phrase guard:
-- no live website copy (home page, questions, help pages, landing pages such as About us) brings
-- back a promise the legal pages dropped (Yoti, the waiting list, invitation-only joining, sponsors
-- paying for the site, AI crawlers "blocked"). content/legal/promises.json lists those promises.
-- The "Who can join?" answer names no fixed age since AGEFREE-1 (Robert, 10 Dec 2026).
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- 1. A visitor reads the eight questions in the approved order, in both languages.
set local role anon;
select is(
  (select array_agg(live.entry_key order by (live.content ->> 'position')::integer)
   from public.website_content('question', 'RO', 'en') as live),
  array['is-it-free', 'who-owns-my-story', 'ai-training', 'who-can-join', 'age-check',
        'keeping-safe', 'how-do-ads-work', 'class-space'],
  'a visitor reads the eight questions in the approved order in English');
select is(
  (select count(*)::integer from public.website_content('question', 'RO', 'ro') as live
   where live.language_code = 'ro'),
  8, 'the eight questions are live in Romanian too');
select is(
  (select live.content ->> 'isLegal' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'ai-training'),
  'true', 'the AI question is marked as legal wording, so the editor reminds staff');
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'who-can-join'),
  'Anyone 18 or over, from any country, without an invitation. Under-18s can join once the age check is ready. The minimum age depends on the country you live in, and younger members may need a parent or guardian to agree first.',
  'the answer to "Who can join?" matches the published Terms (18 or over, no invitation)');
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
     and versions.content ->> 'answer' not like '%31 ianuarie%'),
  2, '"Is it free?" has an English and a Romanian version from 1 Feb 2027 without the offer line');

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
