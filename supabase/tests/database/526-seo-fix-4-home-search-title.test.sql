-- Database test: the home page's search title (bundle SEO-FIX-4; migration
-- 20270205101130_seo_fix_4_home_search_title).
-- Covers: a visitor reading the live home page in English and in Romanian gets a search title that
-- says what the site is, within 60 characters (Bing's advice, 14 Dec 2026), and the page still passes the publish
-- checks so staff can edit it.
-- No policy or table is added, so there is no allowed and denied pair; the visitor reads go
-- through website_content(), as the home page does. Test data: none.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

select is(
  (select content #>> '{search,title}'
   from public.website_content('home_page', 'RO', 'en') where entry_key = 'home'),
  'Read and write stories and poems online, free',
  'the English home page has a search title that says what the site is');

select is(
  (select content #>> '{search,title}'
   from public.website_content('home_page', 'RO', 'ro') where entry_key = 'home'),
  'Citește și scrie povești și poezii online, gratuit',
  'the Romanian home page has its own search title');

-- The site's name joins the title only while both fit in 60 characters (src/lib/searchTitle.ts):
-- it does in English, and the longer Romanian title of S1-E11-85 goes out without it.
select ok(
  (select bool_and(char_length(content #>> '{search,title}') <= 60)
   from (select content from public.website_content('home_page', 'RO', 'en')
         union all select content from public.website_content('home_page', 'RO', 'ro')) as pages),
  'each search title stays within 60 characters');

select is(
  (select public.cms_home_page_problems(content) || public.cms_search_problems(content -> 'search')
   from public.website_content('home_page', 'RO', 'en') where entry_key = 'home'),
  array[]::text[],
  'the English home page still passes the publish checks');

select is(
  (select public.cms_home_page_problems(content) || public.cms_search_problems(content -> 'search')
   from public.website_content('home_page', 'RO', 'ro') where entry_key = 'home'),
  array[]::text[],
  'the Romanian home page still passes the publish checks');

select * from finish();
rollback;
