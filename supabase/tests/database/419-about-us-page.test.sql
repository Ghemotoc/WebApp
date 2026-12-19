-- Database test: the "About us" page (bundle ABOUT-1, board J35-AboutUs; Robert, 30 Nov 2026,
-- 20:02 UTC, for the Google AdSense site review), rebuilt in ABOUT-3 (board v5.8, approved by
-- Robert, 19 Dec 2026, 16:29 UTC): the cover wall hero, mission and values, the name, the
-- founder's story, Meet Robert, why it matters, the UN goals, the journey, the promises, ways to
-- help and Contact us.
-- Covers: the page is live for a visitor at /c/about, in both languages, opens with its hero and
-- ends with a button to Contact us; it names no company (Robert, 27 Nov 2026: no Magic Coffin
-- anywhere; his surname now shows only in his LinkedIn address, 19 Dec 2026, 15:21 UTC); the ads
-- line says ads are never personalised; it passes the same publish checks as any page, so staff
-- can edit and publish it in the page builder.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- 1. A visitor reads the page through the public read, live today, in English and Romanian.
set local role anon;
select is(public.landing_page('about')->>'state', 'live', 'a visitor sees the About us page live');
select is(public.landing_page('about')->'content'->'blocks'->0->'en'->>'title',
  'Every story starts as a', 'the About us page opens with its hero in English');
select is(public.landing_page('about')->'content'->'blocks'->0->'ro'->>'title',
  'Orice poveste începe ca un', 'the About us page has its hero in Romanian too');
select is(public.landing_page('about')->'content'->'blocks'->0->>'showcase', 'cover_wall',
  'the About us hero shows the wall of story covers');
select is(public.landing_page('about')->'content'->'blocks'->10->>'link', '/contact',
  'the About us page ends with a button to Contact us');

-- 2. The copy names no company (Robert, 27 Nov 2026).
select ok(
  (public.landing_page('about')->'content')::text !~* 'magic coffin',
  'the About us page names no company');

-- 3. The ads line says ads are never personalised, and drops the under-16 promise (ADS-2).
select ok(
  strpos((public.landing_page('about')->'content')::text,
    'Ads are never personalised, never inside a story and never in class spaces.') > 0
  and strpos((public.landing_page('about')->'content')::text,
    'Reclamele nu sunt niciodată personalizate, nu apar în povești și nu apar în spațiile pentru clase.') > 0,
  'the About us page says ads are never personalised, in English and Romanian');
select ok(
  (public.landing_page('about')->'content')::text !~* '(for anyone under 16|pentru cei sub 16 ani)',
  'the About us page no longer promises no ads for anyone under 16');

-- 4. The live version passes the editor's publish checks, so staff can change and publish it.
reset role;
select is(
  (select count(*)::int
   from public.landing_pages as pages
   where pages.slug = 'about'
     and pages.page_type = 'information'
     and cardinality(public.landing_page_problems(pages.page_type,
       (public.landing_page_live_version(pages.id)).content)) = 0),
  1,
  'the About us page is an information page whose live version passes the publish checks');

select * from finish();
rollback;
