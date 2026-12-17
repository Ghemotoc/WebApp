-- Database tests for the tightened Help pages and About us (COPY-HALF-8; migration
-- copyhalf8_help_and_about). What it proves: the new words are live in both languages, every
-- help page still passes the checks Publish runs, About us still passes its own checks, and the
-- stale "1,000 classics in 13 languages" line is gone.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

select is(
  (select live.content ->> 'body' like '%Take everything with you, any time.%'
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'how-to-download-data' and live.language_code = 'en'),
  true, 'Help: Download data and stories opens with the shorter English line');

select is(
  (select live.content ->> 'body' like '%Ia totul cu tine, oricând.%'
   from public.cms_live_versions('help_page') as live
   where live.entry_key = 'how-to-download-data' and live.language_code = 'ro'),
  true, 'Help: Download data and stories opens with the shorter Romanian line');

select is(
  (select count(*) from public.cms_live_versions('help_page') as live
   where cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'every live help page passes the checks Publish runs');

select is(
  (select count(*) from public.landing_page_versions as about_version
   join public.landing_pages as about_page on about_page.id = about_version.page_id
   where about_page.slug = 'about' and about_version.user_id is null
     and (about_version.content::text like '%13 languages%'
          or about_version.content::text like '%13 limbi%')),
  0::bigint, 'About us no longer says the classics come in 13 languages');

select is(
  (select count(*) from public.landing_page_versions as about_version
   join public.landing_pages as about_page on about_page.id = about_version.page_id
   where about_page.slug = 'about' and about_version.status = 'published'
     and cardinality(public.landing_page_problems('information', about_version.content)) > 0),
  0::bigint, 'About us still passes the checks Publish runs');

select * from finish();
rollback;
