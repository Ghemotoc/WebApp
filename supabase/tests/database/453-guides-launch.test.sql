-- Database tests for the launch guides (story GUIDES-6; migration guides6_launch_guides).
-- What it proves (criterion 2: the 12 launch guides are published and in the sitemap):
-- - the six areas, the Guides home's words and the author Robert are live;
-- - the 12 launch guides are published in English, each credited to Robert, in a live area;
-- - every seeded guide, area and author passes the checks Publish runs (cms_content_problems()),
--   so staff can edit and publish them again without a fix first;
-- - every related guide leads to a live guide, and no text names the brand outright (it comes
--   from the brand settings through {{productName}});
-- - each launch guide is in the sitemap at Romania's English pages, and each moved guide at its
--   Romanian pages too;
-- - each place in the app has the picks it shows (GUIDES-5): three for Start here and for Home,
--   four for the hub, three for the Write page.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create temporary table launch (entry_key text primary key) on commit drop;
grant select on launch to anon;
insert into launch values
  ('how-to-start-a-story'), ('finding-a-story-idea'), ('planning-without-a-plan'),
  ('making-characters-people-care-about'), ('goals-conflict-and-stakes'), ('writing-dialogue'),
  ('show-and-tell'), ('writing-in-chapters'), ('hooks-at-the-end-of-a-chapter'),
  ('writing-your-first-poem'), ('editing-your-own-draft'), ('giving-and-getting-feedback');

select is(
  (select array_agg(live.entry_key order by (live.content ->> 'order')::integer)
   from public.cms_live_versions('guide_area') as live where live.language_code = 'en'),
  array['home', 'start', 'characters', 'scenes-and-structure', 'serial-writing',
        'poems-plays-non-fiction', 'edit-and-share'],
  'the Guides home and the six areas are live, in staff''s order');

select is(
  (select live.content ->> 'name' from public.cms_live_versions('guide_author') as live
   where live.entry_key = 'robert' and live.language_code = 'en'),
  'Robert', 'the author Robert is live');

set local role anon;
select is(
  (select count(*) from public.published_guides('RO', 'en') as live
   join launch on launch.entry_key = live.entry_key
   where live.language_code = 'en' and live.content ->> 'author' = 'robert'),
  12::bigint, 'a visitor reads the 12 launch guides in English, each by Robert');
reset role;

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where cardinality(public.cms_content_problems(live)) > 0)
  + (select count(*) from public.cms_live_versions('guide_area') as live
     where cardinality(public.cms_content_problems(live)) > 0)
  + (select count(*) from public.cms_live_versions('guide_author') as live
     where cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'every live guide, area and author passes the checks Publish runs');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where not exists (select 1 from public.cms_live_versions('guide') as target
                     where target.entry_key = related.entry_key)),
  0::bigint, 'every related guide leads to a live guide');

-- Guide text never names the brand outright: scripts/find-hard-coded-brand-values.test.ts
-- already scans the seeding migration for that, so it isn't repeated here.

select is(
  (select count(*) from launch
   where not exists (
     select 1 from public.sitemap_entries() as listed
     where listed.path like '/ro/en/guides/%/' || launch.entry_key)),
  0::bigint, 'each launch guide is in the sitemap');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path in ('/ro/ro/guides/start/your-first-chapter',
     '/ro/ro/guides/start/show-then-tell', '/ro/ro/guides/start/keeping-the-work-yours')),
  3::bigint, 'the moved guides are in the sitemap at the Romanian pages too');

select is(
  (select jsonb_object_agg(place, total) from (
     select place, count(*) as total
     from public.cms_live_versions('guide') as live
     cross join lateral jsonb_array_elements_text(live.content -> 'picks') as picked (place)
     where live.language_code = 'en'
     group by place) as counts),
  '{"guides_home": 3, "home": 3, "hub": 4, "write": 3}'::jsonb,
  'each place in the app has its picks');

select * from finish();
rollback;
