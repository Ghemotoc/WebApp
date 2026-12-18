-- Database test: genre pages' search words and the sitemap's genre step (bundle SEO-FIX-6;
-- migration 20270205101132_seo_fix_6_genre_pages; Robert, 14 Dec 2026: every genre, and any
-- added later, gets its own page, made from the database with no AI).
-- Covers: a genre for every age has a head with its Romanian name; it is listed only from
-- tag_page_story_minimum() (1 since SAVED-1) searchable stories; an 18+ genre and an unknown slug have no head;
-- a visitor (anon) may ask for a head; the sitemap lists exactly the genre pages with enough
-- stories, so a new genre joins by itself.
-- No policy or table is added, so there is no allowed and denied pair; the reads go through the
-- security definer functions as the server does. Test data: the seed's stories, with one genre
-- given to six searchable stories and one new genre made here.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- 1. Unknown and 18+ genres have no head.
select is(public.story_list_search_head('genre', 'no_such_genre'), null,
  'an unknown genre has no head');
select is(public.story_list_search_head('genre', 'erotica'), null,
  'an 18+ genre has no page for search engines');

-- 2. A genre for every age is named from the database, in Romanian.
select is(public.story_list_search_head('genre', 'family_saga') ->> 'name', 'Saga de familie',
  'a genre page is named with the genre''s Romanian name');

-- 3. Six searchable stories in one genre: the page is listed and names at most 12 of them.
update public.stories
set genre_slugs = array_append(array_remove(genre_slugs, 'family_saga'), 'family_saga')
where stories.id in (select stories.id from public.stories
                     where public.story_is_searchable(stories.id) order by stories.id limit 6);

select is(
  (public.story_list_search_head('genre', 'family_saga') ->> 'story_count')::int,
  (select count(*)::int from public.stories
   where stories.genre_slugs @> array['family_saga'] and public.story_is_searchable(stories.id)),
  'the head counts the genre''s listed stories');
select is(
  (public.story_list_search_head('genre', 'family_saga') ->> 'is_listed')::boolean,
  (select count(*) >= public.tag_page_story_minimum() from public.stories
   where stories.genre_slugs @> array['family_saga'] and public.story_is_searchable(stories.id)),
  'a genre page is listed exactly from the minimum number of listed stories');

-- 4. A genre added later has a head straight away, and no sitemap entry until stories use it.
insert into public.genres (position, group_key, slug, name_en, name_ro, minimum_rating)
values (9999, 'fiction', 'test_new_genre', 'Test new genre', 'Gen nou de test', 'all_ages');
select is(public.story_list_search_head('genre', 'test_new_genre') ->> 'is_listed', 'false',
  'a new genre with no stories has a head that says it is not listed yet');

-- 5. The sitemap lists exactly the genre pages search engines may list.
select set_eq(
  $$ select path from public.sitemap_entries() where path like '/discover/g/%' $$,
  $$ select '/discover/g/' || genres.slug from public.genres
     where (public.story_list_search_head('genre', genres.slug) ->> 'is_listed')::boolean $$,
  'the sitemap lists exactly the genre pages search engines may list');
select ok(
  not exists (select 1 from public.sitemap_entries() where path = '/discover/g/test_new_genre'),
  'a genre with too few stories stays out of the sitemap');

-- 6. A visitor may ask for a head, as the server does with the anon key.
set local role anon;
select lives_ok(
  $$ select public.story_list_search_head('genre', 'family_saga') $$,
  'a visitor may read a genre page''s head');
reset role;

select * from finish();
rollback;
