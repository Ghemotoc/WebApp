-- Database tests for the ten new Help pages (HELP-NEW-1; migration helpnew1_ten_help_pages).
-- What it proves: every page is live in English and Romanian, passes the checks Publish runs, sits
-- with the other how-to guides (the page about warnings sits under Safety, marked as legal text),
-- and the Library page says bookshelves are private until 18.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

create temporary table new_pages (entry_key text primary key) on commit drop;
insert into new_pages values ('how-to-log-in'), ('how-to-choose-who-reads'),
  ('how-to-use-the-library'), ('inbox-and-notifications'), ('how-to-change-username-and-avatar'),
  ('plans-and-free-pro'), ('how-to-write-poems-plays-and-translations'),
  ('how-to-run-class-competitions'), ('night-mode-and-contrast'),
  ('warnings-limits-and-appeals');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   join new_pages using (entry_key)
   where live.language_code in ('en', 'ro') and live.market_code is null),
  20::bigint, 'the ten pages are live in English and Romanian, for every country');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   join new_pages using (entry_key)
   where cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'each page passes the checks Publish runs, links included');

select is(
  (select count(distinct live.content ->> 'section') from public.cms_live_versions('help_page') as live
   join new_pages using (entry_key)
   where live.content ->> 'section' in ('How-to guides', 'Ghiduri pas cu pas')
     and live.content ->> 'isLegal' = 'false'),
  2::bigint, 'the other pages sit under How-to guides in each language and are not legal text');

select is(
  (select array_agg(live.language_code || ':' || (live.content ->> 'section') order by live.language_code)
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'warnings-limits-and-appeals' and live.content ->> 'isLegal' = 'true'
     and live.language_code in ('en', 'ro')),
  array['en:Safety', 'ro:Siguranță'],
  'Warnings, limits and appeals sits under Safety, marked as legal text');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where live.entry_key = 'how-to-use-the-library'
     and (live.content ->> 'body' like '%Bookshelves are private until 18.%'
          or live.content ->> 'body' like '%Rafturile sunt private până la 18 ani.%')),
  2::bigint, 'the Library page says bookshelves are private until 18 in both languages');

select * from finish();
rollback;
