-- Database test: the "About us" page (bundle ABOUT-1, board J35-AboutUs; Robert, 30 Nov 2026,
-- 20:02 UTC, for the Google AdSense site review).
-- Covers: the page is live for a visitor at /c/about, in both languages, opens with its hero and
-- ends with a button to Contact us; it names Robert by first name only and no company; it passes
-- the same publish checks as any page, so staff can edit and publish it in the page builder.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- 1. A visitor reads the page through the public read, live today, in English and Romanian.
set local role anon;
select is(public.landing_page('about')->>'state', 'live', 'a visitor sees the About us page live');
select is(public.landing_page('about')->'content'->'blocks'->0->'en'->>'title',
  'A home for writing and reading.', 'the About us page opens with its hero in English');
select is(public.landing_page('about')->'content'->'blocks'->0->'ro'->>'title',
  'Un loc pentru scris și citit.', 'the About us page has its hero in Romanian too');
select is(public.landing_page('about')->'content'->'blocks'->5->>'link', '/contact',
  'the About us page ends with a button to Contact us');

-- 2. The copy names no company and no surname (Robert, 27 and 30 Nov 2026).
select ok(
  (public.landing_page('about')->'content')::text !~* '(magic coffin|stănescu|stanescu)',
  'the About us page names no company and gives the founder''s first name only');

-- 3. The ads line says ads are never personalised, and drops the under-16 promise (ADS-2).
select ok(
  strpos((public.landing_page('about')->'content')::text,
    'Ads are never personalised, and there are none in class spaces.') > 0
  and strpos((public.landing_page('about')->'content')::text,
    'Reclamele nu sunt niciodată personalizate și nu apar în spațiile de clasă.') > 0,
  'the About us page says ads are never personalised, in English and Romanian');
select ok(
  (public.landing_page('about')->'content')::text !~* '(for anyone under 16|pentru cei sub 16 ani)',
  'the About us page no longer promises no ads for anyone under 16');

-- 4. "Who can join?" is open sign-up: no invitation and no waiting list (SIGNUP-2, FAQ-LEGAL-1).
select ok(
  strpos((public.landing_page('about')->'content')::text,
    'Anyone old enough for the country they live in, without an invitation.') > 0
  and (public.landing_page('about')->'content')::text !~* '(waiting list|lista de așteptare)',
  'the About us page says anyone old enough for their country can join, with no waiting list (OFFER-1)');

-- 5. The live version passes the editor's publish checks, so staff can change and publish it.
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
