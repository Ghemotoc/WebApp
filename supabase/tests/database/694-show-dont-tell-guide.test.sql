-- Database tests for the full guide "Show, don't tell" (story S1-E11-69; migration
-- s1_e11_69_show_dont_tell_guide).
-- What it proves (the criteria of BUILD ORDER, 23 Dec 2026): show-and-tell keeps its address and
-- has the full text and title; it passes the checks Publish runs; it holds the place of the short
-- guide on the Write page; the short guide is in no list and not in the sitemap, in any language,
-- while its texts are kept; and no live guide leads to it. The forwards are tested in
-- src/features/guides/lib/movedHelpPages.test.ts and e2e/guides.spec.ts.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

select results_eq(
  $$ select live.content ->> 'title', live.content ->> 'area',
       live.content -> 'steps' -> 0 ->> 'heading'
     from public.cms_live_versions('guide') as live
     where live.entry_key = 'show-and-tell' and live.language_code = 'en' $$,
  $$ values ('Show, don''t tell: when to show and when to tell', 'scenes-and-structure',
       'See one writer do both: A Christmas Carol') $$,
  'readers see the full guide at the address it had');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key = 'show-and-tell'
     and cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'it passes the checks Publish runs, its links included');

select is(
  (select live.content -> 'picks' from public.cms_live_versions('guide') as live
   where live.entry_key = 'show-and-tell' and live.language_code = 'en'),
  '["hub", "write"]'::jsonb, 'it keeps its place on the hub and gets the one on the Write page');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where live.entry_key = 'show-and-tell' and live.language_code = 'en'
     and exists (select 1 from public.cms_live_versions('guide') as target
                 where target.entry_key = related.entry_key)),
  3::bigint, 'its three related guides are live');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key = 'show-then-tell'),
  0::bigint, 'the short guide is in no list of guides, in any language');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path like '%/show-then-tell'),
  0::bigint, 'the short guide is not in the sitemap');

select is(
  (select array_agg(versions.language_code order by versions.language_code)
   from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.entry_key = 'show-then-tell'
     and not versions.is_removal),
  array['en', 'ro'], 'its texts are kept, so staff can restore them');

select is(
  (select string_agg(live.entry_key, ', ') from public.cms_live_versions('guide') as live
   where live.content -> 'related' ? 'show-then-tell'),
  null, 'no guide leads to the short one');

select is(
  (select string_agg(languages.language_code, ', ')
   from unnest(array['ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'])
     as languages (language_code)
   where not exists (
     select 1 from public.website_content('guide', null, languages.language_code) as shown
     where shown.entry_key = 'show-and-tell' and shown.language_code = languages.language_code)),
  null, 'a reader gets the full guide in every language, Romanian too');

select * from finish();
rollback;
