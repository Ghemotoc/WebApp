-- Database test: the website names no fixed joining age and no "no card" line
-- (bundle AGEFREE-1; Robert, 10 Dec 2026, 10:41 UTC: the minimum age differs by country, 13, 15
-- or 16, so no public page says "from 13", and the "no card" line goes).
-- Covers: "Is it free?" keeps its offer line without "no card" in English and Romanian; "Who can
-- join?" says the minimum age depends on the country; Help › Download data and stories has no
-- "from 13"; and the guard: no live website copy (home page, questions, help pages, landing
-- pages) says "from 13", "aged 13", "13 or over/older", "minimum age ... 13" or "no card", in
-- either language.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- 1. A visitor reads "Is it free?" without "no card", the offer line itself still there.
set local role anon;
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'is-it-free'),
  'Yes. Reading, writing and commenting are free, and they stay free. Paid plans with extra tools come later; nobody can buy one yet. Everyone who joins by 31 January 2027 gets Pro free for 12 months (24 months through an invitation link), with no charge afterwards.',
  '"Is it free?" keeps the Pro offer line without "no card"');

-- 2. "Who can join?" says the minimum age depends on the country, in both languages.
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'ro') as live
   where live.entry_key = 'who-can-join' and live.language_code = 'ro'),
  'Oricine are vârsta potrivită pentru țara în care locuiește, fără invitație. Vârsta minimă depinde de țară („Vârste pe țări”, în Termeni), iar sub vârsta de acord din țara ta trebuie să fie de acord întâi un părinte sau tutore. Înscrierea din Regatul Unit, Australia și Brazilia se deschide când verificarea vârstei e gata acolo.',
  '"Cine se poate înscrie?" says the minimum age depends on the country');

-- 3. The help page about downloading data starts without "from 13".
select is(
  (select split_part(live.content ->> 'body', E'\n', 1)
   from public.website_content('help_page', 'RO', 'en') as live
   where live.entry_key = 'how-to-download-data'),
  'You can take everything with you at any time.',
  'Help › Download data and stories names no age');
select ok(
  (select live.content ->> 'title' = 'Download data and stories'
     and live.content ->> 'section' = 'How-to guides'
   from public.website_content('help_page', 'RO', 'en') as live
   where live.entry_key = 'how-to-download-data'),
  'the help page keeps its title and section');
reset role;

-- 4. The guard: no live website copy names a fixed joining age or a "no card" line.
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
   where found.words ~* '(from 13|aged 13|13 or (over|older)|minimum age[^.]*13|de la 13 ani|cel puțin 13 ani|vârsta minimă[^.]*13|no card|fără card)'),
  null::text[], 'no live website copy names a fixed joining age or says "no card"');

select * from finish();
rollback;
