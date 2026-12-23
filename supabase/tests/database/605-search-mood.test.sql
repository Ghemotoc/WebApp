-- Database tests for the mood filter in Search (story S1-E5-16, SEARCH-MOOD; approved by Robert,
-- 23 Dec 2026). The filter itself is browse_stories(mood_slug => …) from MOODS-2 (test 546); this
-- file proves that it works together with a search, which story S1-E5-16 was the first to need.
-- What it proves:
-- - a search with a mood keeps only the stories that match both the words and the mood;
-- - the total counts the same stories, so "Show more results" is right;
-- - a mood that no found story has gives an empty list with a total of 0;
-- - it narrows a "Most read" search too, and works beside another filter;
-- - it never shows a story the reader may not see (CLAUDE.md rule 18);
-- - a visitor and a member may read the list of moods the drop-down offers.
-- Personas: adult_writer (…01) writes; the reader is a signed-out visitor, then teacher (…07, an
-- adult). Test data: four stories with a made-up word in the title; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
create function pg_temp.sign_in(member_id uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
    set_config('request.jwt.claims',
               json_build_object('role', 'authenticated', 'sub', member_id)::text, true);
$$;

-- The stories: two sad (one of them finished), one funny, and one sad story rated 16+.
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, mood_slugs, first_published_at, last_chapter_published_at)
select '00000000-0000-4000-8000-000000000001', made.slug, made.title, 'x', 'en',
  (select id from public.categories where slug = 'fiction'), made.completion::public.completion_status,
  made.rating::public.story_rating, made.moods, now(), now()
from (values
  ('moodsearch-sad', 'Quibblemoor one', 'ongoing', 'all_ages', array['sad', 'hopeful']),
  ('moodsearch-sad-done', 'Quibblemoor two', 'completed', 'all_ages', array['sad']),
  ('moodsearch-funny', 'Quibblemoor three', 'ongoing', 'all_ages', array['funny']),
  ('moodsearch-older', 'Quibblemoor four', 'ongoing', '16_plus', array['sad'])
) as made (slug, title, completion, rating, moods);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'mser000' || row_number() over (order by stories.slug), 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, now()
from public.stories where stories.slug like 'moodsearch-%';

-- The slugs on a page, sorted, so a test reads the answer in one line.
create function pg_temp.slugs_of(page jsonb) returns text[] language sql as $$
  select coalesce(array_agg(card ->> 'slug' order by card ->> 'slug'), '{}')
  from jsonb_array_elements(page -> 'stories') as card;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

select pg_temp.sign_out();

select is(
  pg_temp.slugs_of(public.browse_stories('search', 'quibblemoor')),
  array['moodsearch-funny', 'moodsearch-sad', 'moodsearch-sad-done'],
  'a search without a mood finds every story the visitor may see, as before');
select is(
  pg_temp.slugs_of(public.browse_stories('search', 'quibblemoor', mood_slug => 'sad')),
  array['moodsearch-sad', 'moodsearch-sad-done'],
  'a search with the sad mood keeps only the sad stories, and never the 16+ one for a visitor');
select is(
  (public.browse_stories('search', 'quibblemoor', page_size => 1, mood_slug => 'sad') ->> 'total')::integer,
  2,
  'the total counts the stories with the mood, not only the page');
select is(
  pg_temp.slugs_of(public.browse_stories('search', 'quibblemoor', sort_order => 'popular',
                                         mood_slug => 'funny')),
  array['moodsearch-funny'],
  'a most read search keeps to the mood too');
select is(
  pg_temp.slugs_of(public.browse_stories('search', 'quibblemoor', completion => 'completed',
                                         mood_slug => 'sad')),
  array['moodsearch-sad-done'],
  'the mood works beside the status filter');
select is(
  public.browse_stories('search', 'quibblemoor', mood_slug => 'scary') - 'popular_in',
  '{"total": 0, "stories": []}'::jsonb,
  'a mood no found story has gives an empty list and a total of 0');
select is(
  (select count(*)::integer from public.moods), 12,
  'a visitor may read the twelve moods the drop-down offers');

-- An adult member also finds the 16+ story.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(
  pg_temp.slugs_of(public.browse_stories('search', 'quibblemoor', mood_slug => 'sad')),
  array['moodsearch-older', 'moodsearch-sad', 'moodsearch-sad-done'],
  'an adult member finds the sad 16+ story too');
select is(
  (select count(*)::integer from public.moods), 12,
  'a member may read the twelve moods too');

select * from finish();
rollback;
