-- Database tests for the language of a list page's newest stories (S1-E18-53).
-- What it proves:
-- - a category, tag, genre and mood page and a saved search give each newest story's own language;
-- - a story that search engines may not list stays out, whatever its language;
-- - visitors and members can ask, as before.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
-- Test data: two stories and a private one by the seed's adult writer; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- The newest stories there are, so they stand among the twelve that each list names.
insert into public.stories (user_id, title, slug, category_id, language_code, rating, visibility,
  first_published_at, genre_slugs, mood_slugs)
select '00000000-0000-4000-8000-000000000001', made.slug, made.slug,
  (select categories.id from public.categories where categories.slug = 'fiction'), made.language, 'all_ages',
  made.visibility::public.story_visibility, now() + interval '1 day', array['mystery'], array['sad']
from (values ('t741-english', 'en', 'public'), ('t741-romanian', 'ro', 'public'), ('t741-private', 'en', 'private'))
  as made (slug, language, visibility);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c741000' || row_number() over (order by slug), 1, 'One', 'It was cold.', 3,
  'published', 'One', 'It was cold.', 3, now()
from public.stories where slug like 't741-%';
insert into public.story_tags (story_id, user_id, tag_id)
select stories.id, stories.user_id, (select tags.id from public.tags where tags.status = 'approved' order by tags.name limit 1)
from public.stories where slug like 't741-%';

/** The test stories in one page's answer, each with its language. */
create function pg_temp.languages(head jsonb) returns text language sql as $$
  select string_agg((story ->> 'slug') || ' ' || (story ->> 'language_code'), ', ' order by story ->> 'slug')
  from jsonb_array_elements(head -> 'stories') as story
  where story ->> 'slug' like 't741-%';
$$;

select is(pg_temp.languages(head), 't741-english en, t741-romanian ro', description)
from (values
  (public.story_list_search_head('category', 'fiction'), 'a category gives each story''s language, and no private story'),
  (public.story_list_search_head('genre', 'mystery'), 'so does a genre'),
  (public.story_list_search_head('mood', 'sad'), 'a mood'),
  (public.story_list_search_head('tag', (select tags.name from public.tags where tags.status = 'approved'
    order by tags.name limit 1)), 'a tag'),
  (public.saved_search_head('fiction/mystery'), 'and a saved search')
) as pages (head, description);

select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select isnt(public.story_list_search_head('genre', 'mystery'), null, 'a visitor can ask for a list');
select isnt(public.saved_search_head('fiction/mystery'), null, 'and for a saved search');
select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select isnt(public.story_list_search_head('genre', 'mystery'), null, 'a member can ask for a list');
select isnt(public.saved_search_head('fiction/mystery'), null, 'and for a saved search too');

select * from finish();
rollback;
