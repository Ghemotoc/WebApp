-- Database test: every open language has its own addresses in search (story S1-E18-02; migration
-- …_s1_e18_02_languages_in_search).
-- Covers: with only English and Romanian open nothing changes; once a language opens, every open
-- market offers it and search engines hear about it, also a language no market names; a closed
-- language stays out of the menu's list and of the sitemap; a closed market never brings a
-- language back; the sitemap lists the new language's pages; a saved search names its genre and
-- mood in every language that has the name.
-- No policy or table is added, so there is no allowed and denied pair; a visitor reads both
-- functions, as the server does. Every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');

-- What a market offers and what search engines hear about it.
create function pg_temp.offered(market text) returns text[] language sql as $$
  select languages from public.website_places() where country_code = market;
$$;
create function pg_temp.listed(market text) returns text[] language sql as $$
  select listed_languages from public.website_places() where country_code = market;
$$;

/* ---------- 1. Only English and Romanian are open: nothing changes ---------- */

select is(pg_temp.listed('RO'), array['ro', 'en'], 'with two languages open, search engines hear about two');
select is(pg_temp.offered('RO'), array['ro', 'en'], 'and the website offers those two');
select is_empty($$ select path from public.sitemap_entries() where path like '/ro/sv%' or path like '/ro/de%' $$,
  'the sitemap has no page in a closed language');

/* ---------- 2. Swedish and German open ---------- */

update public.languages set status = 'open' where code in ('sv', 'de');

select is(pg_temp.listed('RO'), array['ro', 'en', 'de', 'sv'],
  'an open market lists every open language, its own first');
select is(pg_temp.offered('RO'), array['ro', 'en', 'de', 'sv'],
  'and the website offers them, German too, which no market names');
select is(pg_temp.listed('SE'), '{}'::text[], 'a closed market still lists none');
select ok(exists (select 1 from public.sitemap_entries() where path = '/ro/sv/help'),
  'the sitemap lists the help centre in Swedish');
select ok(not exists (select 1 from public.sitemap_entries() where path like '/ro/fr%'),
  'French, still closed, stays out of it');

/* ---------- 3. The only open market closes ---------- */

update public.markets set status = 'closed' where country_code = 'RO';
select is(pg_temp.listed('RO'), '{}'::text[], 'with its market closed, no language is listed');

/* ---------- 4. A saved search names its filters in every language ---------- */

update public.genres set names = '{"sv": "Romantik"}' where slug = 'romance';
update public.moods set names = '{"sv": "Ledsen"}' where slug = 'sad';

set local role anon;
select is(public.saved_search_head('romance/sad') -> 'genre_names' ->> 'sv', 'Romantik',
  'a visitor reads the genre''s Swedish name');
select is(public.saved_search_head('romance/sad') -> 'mood_names' ->> 'sv', 'Ledsen',
  'and the mood''s');
select is(public.saved_search_head('poetry/sad') ->> 'genre_names', null,
  'a page without a genre names none');
reset role;

-- The saved-search head still checks its stories in one go (S1-E5-19): one at a time took over two
-- seconds with 20,000 stories.
select matches(
  pg_get_functiondef('public.saved_search_head(text)'::regprocedure), 'searchable_stories_among',
  'the head of a saved search checks its stories in one read');

select * from finish();
rollback;
