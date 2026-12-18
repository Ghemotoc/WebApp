-- Database test: category and tag pages' search words and the sitemap's tag and legal steps
-- (bundle SEO-FIX-5; migration 20270205101131_seo_fix_5_list_pages_in_search).
-- Covers: url_path_segment() encodes a tag like encodeURIComponent(); a tag page counts as
-- listed only from tag_page_story_minimum() (1 since SAVED-1) searchable stories and a category from one;
-- an unknown list has no head; a visitor (anon) may ask for a head; the sitemap lists exactly
-- the tags with enough stories and every legal document with a live version.
-- No policy or table is added, so there is no allowed and denied pair; the reads go through the
-- security definer functions as the server does. Test data: the seed's stories, tags and legal
-- documents, plus one tag with six searchable stories made here.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

-- 1. Address parts encoded like the browser's encodeURIComponent().
select is(public.url_path_segment('set in Romania'), 'set%20in%20Romania',
  'a space becomes %20');
select is(public.url_path_segment('poveste-scurtă'), 'poveste-scurt%C4%83',
  'a letter outside ASCII becomes its UTF-8 bytes');
select is(public.url_path_segment('a_b.c!~*''()'), 'a_b.c!~*''()',
  'the characters encodeURIComponent() keeps stay as they are');

-- 2. The minimum and unknown lists.
select is(public.tag_page_story_minimum(), 1, 'a tag page needs 1 listed story (SAVED-1; it was 5)');
select is(public.story_list_search_head('writer', 'poetry'), null, 'an unknown kind has no head');
select is(public.story_list_search_head('category', 'no_such_category'), null,
  'an unknown category has no head');

-- 3. A category is listed once one searchable story is in it.
select ok(
  (select bool_and(((public.story_list_search_head('category', categories.slug)) ->> 'is_listed')::boolean
                   = (((public.story_list_search_head('category', categories.slug)) ->> 'story_count')::int >= 1))
   from public.categories),
  'a category page is listed exactly when it has a listed story');

-- 4. A tag with six searchable stories: listed, at most 12 stories named, found by a look-alike.
insert into public.tags (name, normalised_name, status)
values ('Pădurea test', public.normalise_tag('Pădurea test'), 'approved');
insert into public.story_tags (story_id, tag_id, user_id)
select searchable.id, (select id from public.tags where name = 'Pădurea test'), searchable.user_id
from (select stories.id, stories.user_id from public.stories
      where public.story_is_searchable(stories.id) order by stories.id limit 6) as searchable;

select is(
  (public.story_list_search_head('tag', 'padurea TEST') ->> 'story_count')::int,
  (select least(count(*), 6)::int from public.stories where public.story_is_searchable(stories.id)),
  'a look-alike spelling finds the tag and counts its listed stories');
select ok(
  jsonb_array_length(public.story_list_search_head('tag', 'Pădurea test') -> 'stories') <= 12,
  'the head names at most 12 stories');

insert into public.tags (name, normalised_name, status)
values ('Așteaptă test', public.normalise_tag('Așteaptă test'), 'waiting');
select is(public.story_list_search_head('tag', 'Așteaptă test'), null,
  'a tag staff haven''t approved has no head');

-- 5. The sitemap lists exactly the tags with enough stories, and every live legal document.
select set_eq(
  $$ select path from public.sitemap_entries() where path like '/discover/t/%' $$,
  $$ select '/discover/t/' || public.url_path_segment(tags.name) from public.tags
     where tags.status = 'approved'
       and (public.story_list_search_head('tag', tags.name) ->> 'is_listed')::boolean $$,
  'the sitemap lists exactly the tag pages search engines may list');
select set_eq(
  $$ select path from public.sitemap_entries() where path like '/legal/%' $$,
  $$ select distinct '/legal/' || documents.slug from public.legal_documents as documents
     join public.legal_document_versions as versions on versions.document_id = documents.id
     where versions.published_at <= now() $$,
  'the sitemap lists every legal document with a live version');

-- 6. A visitor may ask for a head, as the server does with the anon key.
set local role anon;
select lives_ok(
  $$ select public.story_list_search_head('category', 'poetry') $$,
  'a visitor may read a category page''s head');
reset role;

select * from finish();
rollback;
