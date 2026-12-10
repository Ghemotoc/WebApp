-- Database tests for guides 15 and 16 (story GUIDES-8; migration guides8_villains_story_structure).
-- What it proves: "Writing villains" and "Story structure in three parts" are published in English,
-- credited to Robert, in their areas and places; both pass the checks Publish runs
-- (cms_content_problems()), so staff can edit and publish them again without a fix first; their
-- related guides are live; and both are in the sitemap at Romania's English pages.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

select results_eq(
  $$ select live.entry_key, live.content ->> 'area', (live.content ->> 'order')::integer,
            live.content ->> 'author'
     from public.cms_live_versions('guide') as live
     where live.entry_key in ('writing-villains', 'story-structure-in-three-parts')
       and live.language_code = 'en'
     order by live.entry_key $$,
  $$ values ('story-structure-in-three-parts', 'scenes-and-structure', 4, 'robert'),
            ('writing-villains', 'characters', 3, 'robert') $$,
  'both new guides are live in English, in their areas and places, credited to Robert');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key in ('writing-villains', 'story-structure-in-three-parts')
     and cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'both new guides pass the checks Publish runs');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where live.entry_key in ('writing-villains', 'story-structure-in-three-parts')
     and not exists (select 1 from public.cms_live_versions('guide') as target
                     where target.entry_key = related.entry_key)),
  0::bigint, 'every related guide of the new guides leads to a live guide');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path in ('/ro/en/guides/characters/writing-villains',
                         '/ro/en/guides/scenes-and-structure/story-structure-in-three-parts')),
  2::bigint, 'both new guides are in the sitemap');

select * from finish();
rollback;
