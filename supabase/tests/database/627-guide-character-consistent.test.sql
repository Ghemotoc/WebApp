-- Database tests for the guide "Keeping a character consistent" (story S1-E11-60; migration
-- s1_e11_60_guides_and_teachers_data).
-- What it proves: before 25 December 2026 (Romanian time) no list, address or sitemap has the
-- guide; from that day all three have it, in Characters at place 4, credited to Robert; it passes
-- the checks Publish runs; and there is one version of it, however often the text is added.
-- How it reads two days: romania_today() is replaced inside this test and rolled back with it, so
-- the test gives the same answer on any day it runs. The other guides start on the day a database
-- is built, so step 0 moves them back first.
-- Personas: none. Test data: none.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

/* ---------- 0. The other guides, areas and authors are there already ---------- */

update public.cms_versions as versions
set show_from = date '2026-12-01'
where versions.content_kind in ('guide', 'guide_area', 'guide_author')
  and versions.entry_key <> 'keeping-a-character-consistent';

/* ---------- 1. The day before ---------- */

create or replace function public.romania_today() returns date
language sql stable set search_path = '' as $$ select date '2026-12-24' $$;

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key = 'keeping-a-character-consistent'),
  0::bigint, 'the day before, the guide is not live, so its address shows the missing page');

select is(
  (select count(*) from public.published_guides(null, 'en') as listed
   where listed.entry_key = 'keeping-a-character-consistent'),
  0::bigint, 'the day before, no list of guides has it');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path like '%/keeping-a-character-consistent'),
  0::bigint, 'the day before, the sitemap leaves it out');

/* ---------- 2. The day itself ---------- */

create or replace function public.romania_today() returns date
language sql stable set search_path = '' as $$ select date '2026-12-25' $$;

select results_eq(
  $$ select live.content ->> 'title', live.content ->> 'area',
            (live.content ->> 'order')::integer, live.content ->> 'author'
     from public.cms_live_versions('guide') as live
     where live.entry_key = 'keeping-a-character-consistent' and live.language_code = 'en' $$,
  $$ values ('Keeping a character consistent', 'characters', 4, 'robert') $$,
  'on 25 December the guide is live in Characters, fourth, credited to Robert');

select is(
  (select count(*) from public.published_guides(null, 'en') as listed
   where listed.entry_key = 'keeping-a-character-consistent'),
  1::bigint, 'on 25 December the list of guides has it');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path = '/ro/en/guides/characters/keeping-a-character-consistent'),
  1::bigint, 'on 25 December the sitemap has its English address');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key = 'keeping-a-character-consistent' and live.language_code = 'en'
     and cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'it passes the checks Publish runs, so staff can edit it without a fix first');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where live.entry_key = 'keeping-a-character-consistent' and live.language_code = 'en'
     and exists (select 1 from public.cms_live_versions('guide') as target
                 where target.entry_key = related.entry_key)),
  3::bigint, 'its three related guides are live');

-- S1-E21-04 added the link to the Story Atlas page, as a second version.
select is(
  (select count(*) from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.entry_key = 'keeping-a-character-consistent'
     and versions.language_code = 'en'),
  2::bigint, 'there are two English versions of the guide: the first and the one with the link');

select * from finish();
rollback;
