-- Database tests for a search whose word fits very many stories (S1-E5-59).
-- Above 500 matches, only 500 are scored by relevance, picked by title and then popularity; the
-- rest follow in the same order. What must hold: nothing is lost or shown twice across the pages, the total counts
-- every match, and a story whose title is exactly the search comes first.
-- Test data: 601 stories made for this test, removed with the transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

/* ---------- 0. Test data ---------- */

-- Triggers are off while the rows go in: they would work on every row again for each new one, and
-- 601 rows would take many minutes. The search words are then built once, below.
set local session_replication_role = replica;

-- Story 0 is titled exactly as the search and has no popularity. Stories 1 to 600 hold the word in
-- their title; story n has popularity n, so stories 1 to 100 are outside the most popular 500.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  visibility, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9770-' || lpad(n::text, 12, '0'))::uuid,
  '00000000-0000-4000-8000-000000000007', 'common770-' || n,
  case when n = 0 then 'Zzword' else 'Zzword tale ' || lpad(n::text, 3, '0') end,
  'ro', (select id from public.categories where slug = 'fiction'), 'all_ages', 'public', now(), now()
from generate_series(0, 600) as n;
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at)
select replace(stories.id::text, '-9770-', '-9771-')::uuid, stories.id, stories.user_id,
  'cz' || lpad(substr(stories.slug, 11), 6, '0'), 1, 'One', 'x', 1, 'published', 'One',
  'A chapter.', 2, now()
from public.stories where stories.slug like 'common770-%';
insert into public.story_scores (story_id, score, computed_at)
select stories.id, substr(stories.slug, 11)::integer, now()
from public.stories where stories.slug like 'common770-%';
-- A second word for the title rule: 600 stories with no popularity at all hold it only in their
-- description, and one, late in the alphabet, holds it in its title.
insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating,
  visibility, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9772-' || lpad(n::text, 12, '0'))::uuid,
  '00000000-0000-4000-8000-000000000007', 'plain770-' || lpad(n::text, 3, '0'),
  case when n = 0 then 'Zzz about qqterm' else 'Aaa tale ' || lpad(n::text, 3, '0') end,
  case when n = 0 then 'A story.' else 'A story with qqterm in it.' end,
  'ro', (select id from public.categories where slug = 'fiction'), 'all_ages', 'public', now(), now()
from generate_series(0, 600) as n;
update public.stories set slug = 'plain770-zzz' where slug = 'plain770-000';
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at)
select replace(stories.id::text, '-9772-', '-9773-')::uuid, stories.id, stories.user_id,
  'cy' || lpad(substr(stories.id::text, 31), 6, '0'), 1, 'One', 'x', 1, 'published', 'One',
  'A chapter.', 2, now()
from public.stories where stories.slug like 'plain770-%';
set local session_replication_role = origin;
select count(public.refresh_story_search_document(stories.id))
from public.stories where stories.slug like 'common770-%' or stories.slug like 'plain770-%';

-- Every page of the search, as a visitor reads them: 60 stories a page.
create temporary table read_pages (place integer, slug text);
grant all on read_pages to anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
set local role anon;
insert into read_pages
select page.number * 60 + card.place, card.story ->> 'slug'
from generate_series(0, 10) as page (number)
cross join lateral jsonb_array_elements(
  public.browse_stories('search', 'zzword', page_size => 60, page_offset => page.number * 60)
    -> 'stories') with ordinality as card (story, place);

/* ---------- 1. The checks ---------- */

select is(
  (public.browse_stories('search', 'zzword') ->> 'total')::integer, 601,
  'the total counts every story that fits the word');
reset role;
select is((select count(*)::integer from read_pages), 601, 'the pages hold 601 places');
select is((select count(distinct slug)::integer from read_pages), 601, 'and no story twice');
select is((select slug from read_pages where place = 1), 'common770-0',
  'the story titled exactly as the search comes first, however few read it');
select is((select slug from read_pages where place = 2), 'common770-600',
  'then the most popular');
select results_eq(
  $$ select slug from read_pages where place > 501 order by place $$,
  $$ select 'common770-' || n from generate_series(100, 1, -1) as n $$,
  'the stories past the 500 most popular follow in order of popularity');
select is(
  public.browse_stories('search', 'qqterm') -> 'stories' -> 0 ->> 'slug', 'plain770-zzz',
  'with no popularity to go by, a title that holds the word comes first');

select * from finish();
rollback;
