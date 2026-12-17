-- Database test: mood pages' search words and the sitemap's mood step (MOODS-3; migration
-- 20270205101212_moods3_mood_pages; Robert, 17 Dec 2026: every mood gets a page, listed from one
-- story).
-- Covers: a mood has a head with its Romanian name; an unknown slug has none; the page is listed
-- from one searchable story; a visitor (anon) may ask for a head; the sitemap lists exactly the
-- mood pages that may be listed.
-- No policy or table is added, so there is no allowed and denied pair; the reads go through the
-- security definer functions as the server does. Test data: the seed's stories, seed01 published
-- and marked sad; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- 1. An unknown mood has no head; a known one is named in Romanian.
select is(public.story_list_search_head('mood', 'no_such_mood'), null, 'an unknown mood has no head');
select is(public.story_list_search_head('mood', 'sad') ->> 'name', 'Trist',
  'a mood page is named with the mood''s Romanian name');

-- 2. With no story marked scary, the scary page has a head that says it is not listed yet.
update public.stories set mood_slugs = '{}' where mood_slugs @> array['scary'];
select is(public.story_list_search_head('mood', 'scary') ->> 'is_listed', 'false',
  'a mood no listed story carries is not listed yet');

-- 3. One searchable story marked sad (adult_writer's seed01, published and public here): the page
-- is listed.
update public.stories
set mood_slugs = array['sad'], first_published_at = coalesce(first_published_at, now()),
    visibility = 'public', class_only = false, is_app_only = false
where stories.id = '00000000-0000-4000-9000-000000000001';
select is((public.story_list_search_head('mood', 'sad') ->> 'is_listed')::boolean, true,
  'a mood page is listed from one listed story');

-- 4. The sitemap lists exactly the mood pages search engines may list.
select set_eq(
  $$ select path from public.sitemap_entries() where path like '/discover/m/%' $$,
  $$ select '/discover/m/' || moods.slug from public.moods
     where (public.story_list_search_head('mood', moods.slug) ->> 'is_listed')::boolean $$,
  'the sitemap lists exactly the mood pages search engines may list');
select ok(
  not exists (select 1 from public.sitemap_entries() where path = '/discover/m/scary'),
  'a mood with no listed story stays out of the sitemap');

-- 5. A visitor may ask for a head, as the server does with the anon key.
set local role anon;
select isnt(public.story_list_search_head('mood', 'sad'), null, 'a visitor may read a mood page''s head');
reset role;

select * from finish();
rollback;
