-- Database test: saved-search pages, "/discover/poetry/sad" and the like (SAVED-1; migration
-- 20270205101225_saved1_saved_search_pages; Robert, 17 Dec 2026: Discover's filters give every
-- filtered result a fixed address, a page from one matching story, in one fixed order, at most
-- three filters, listed in the sitemap).
-- Covers: the parts of an address are read in their one order and refused in any other; the head
-- names its filters in both languages and counts only stories with every filter; a page is listed
-- from one story; a visitor may ask for a head; the sitemap lists exactly the combinations a
-- listed story has; tag pages are listed from one story too.
-- No policy or table is added, so there is no allowed and denied pair; the reads go through the
-- security definer functions as the server does. Test data: the seed's story seed01, made a
-- searchable romance poem marked sad; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

-- 1. Reading an address: a form, a genre and a mood in their one order.
select results_eq($$ select * from public.saved_search_parts('poetry/sad') $$,
  $$ values ('poetry'::text, null::text, 'sad'::text) $$, 'a form and a mood');
select results_eq($$ select * from public.saved_search_parts('fiction/romance/sad') $$,
  $$ values ('fiction'::text, 'romance'::text, 'sad'::text) $$, 'a form, a genre and a mood');
select results_eq($$ select * from public.saved_search_parts('romance/sad') $$,
  $$ values (null::text, 'romance'::text, 'sad'::text) $$, 'a genre and a mood');
select is_empty($$ select * from public.saved_search_parts('sad/romance') $$,
  'the parts in another order are no saved search');
select is_empty($$ select * from public.saved_search_parts('poetry') $$,
  'one part alone is no saved search (it has its own page)');
select is_empty($$ select * from public.saved_search_parts('fiction/erotica') $$,
  'an 18+ genre gets no saved search');

-- 2. seed01 becomes a searchable romance poem marked sad.
update public.stories
set category_id = (select categories.id from public.categories where categories.slug = 'poetry'),
    genre_slugs = array['romance'], mood_slugs = array['sad'],
    first_published_at = coalesce(first_published_at, now()),
    visibility = 'public', class_only = false, is_app_only = false
where stories.id = '00000000-0000-4000-9000-000000000001';

select is((public.saved_search_head('poetry/sad') ->> 'is_listed')::boolean, true,
  'a saved-search page is listed from one listed story');
select is(public.saved_search_head('poetry/sad') ->> 'mood_name_en', 'Sad',
  'the head names the mood in English');
select is(public.saved_search_head('poetry/sad') ->> 'mood_name_ro', 'Trist',
  'and in Romanian');
select is((public.saved_search_head('fiction/sad') ->> 'story_count')::integer, 0,
  'a story counts only where it has every filter');

-- 3. The sitemap lists exactly the saved searches a listed story has.
select set_eq(
  $$ select path from public.sitemap_entries()
     where path in ('/discover/poetry/romance', '/discover/poetry/sad', '/discover/romance/sad',
                    '/discover/poetry/romance/sad') $$,
  $$ select path from (values ('/discover/poetry/romance'), ('/discover/poetry/sad'),
       ('/discover/romance/sad'), ('/discover/poetry/romance/sad')) as expected (path) $$,
  'the sitemap lists each combination of a listed story');
select ok(
  not exists (select 1 from public.sitemap_entries() where path = '/discover/fiction/sad'),
  'a combination no listed story has stays out of the sitemap');

-- 4. Tag and genre pages are listed from one story too (Robert, 17 Dec 2026).
select is(public.tag_page_story_minimum(), 1, 'a tag or genre page needs one listed story');

-- 5. A visitor may ask for a head, as the server does with the anon key.
set local role anon;
select isnt(public.saved_search_head('poetry/sad'), null, 'a visitor may read a saved search''s head');
reset role;

select * from finish();
rollback;
