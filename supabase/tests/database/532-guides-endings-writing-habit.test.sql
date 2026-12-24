-- Database tests for guides 17 and 18 (story GUIDES-9; migration guides9_endings_writing_habit).
-- What it proves: "Endings that land" and "Keeping a writing habit" are published in English,
-- credited to Robert, in their areas and places; both pass the checks Publish runs
-- (cms_content_problems()), so staff can edit and publish them again without a fix first; their
-- related guides are live; both are in the sitemap at Romania's English pages; and "Story
-- structure in three parts" now links to "Endings that land" and still passes Publish's checks.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

select results_eq(
  $$ select live.entry_key, live.content ->> 'area', (live.content ->> 'order')::integer,
            live.content ->> 'author'
     from public.cms_live_versions('guide') as live
     where live.entry_key in ('endings-that-land', 'keeping-a-writing-habit')
       and live.language_code = 'en'
     order by live.entry_key $$,
  $$ values ('endings-that-land', 'scenes-and-structure', 5, 'robert'),
            ('keeping-a-writing-habit', 'serial-writing', 3, 'robert') $$,
  'both new guides are live in English, in their areas and places, credited to Robert');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key in ('endings-that-land', 'keeping-a-writing-habit',
                            'story-structure-in-three-parts')
     and cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'both new guides and the updated Story structure pass the checks Publish runs');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where live.entry_key in ('endings-that-land', 'keeping-a-writing-habit',
                            'story-structure-in-three-parts')
     and not exists (select 1 from public.cms_live_versions('guide') as target
                     where target.entry_key = related.entry_key)),
  0::bigint, 'every related guide of the three guides leads to a live guide');

select is(
  (select count(*) from public.sitemap_entries() as listed
   where listed.path in ('/ro/en/guides/scenes-and-structure/endings-that-land',
                         '/ro/en/guides/serial-writing/keeping-a-writing-habit')),
  2::bigint, 'both new guides are in the sitemap');

-- The order of the three links is not checked: the later text of the guide (S1-E11-67) has another.
select ok(
  (select live.content -> 'related' ? 'endings-that-land'
   from public.cms_live_versions('guide') as live
   where live.entry_key = 'story-structure-in-three-parts' and live.language_code = 'en'),
  'Story structure in three parts links to Endings that land');

-- Read from the page's history: the later text (S1-E11-67) has a title of its own.
select ok(
  exists (select 1 from public.cms_versions as versions
          where versions.content_kind = 'guide'
            and versions.entry_key = 'story-structure-in-three-parts'
            and versions.language_code = 'en' and versions.status = 'published'
            and versions.content ->> 'title' = 'Story structure in three parts'
            and versions.content -> 'related' ? 'endings-that-land'),
  'the updated Story structure keeps the rest of its text');

select * from finish();
rollback;
