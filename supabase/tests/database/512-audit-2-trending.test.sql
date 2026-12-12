-- Database tests for the home page's Trending shelf (AUDIT-2, after-go-live audit 12 Dec 2026).
-- What it proves:
-- - browse_stories() accepts the 'trending' list;
-- - it holds only stories the ranking job scored above 0, so an unread story is never trending;
-- - a score of exactly 0 doesn't count;
-- - the popular list still holds every story, read or not.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

create function pg_temp.slugs(answer jsonb) returns text language sql as $$
  select coalesce(string_agg(story ->> 'slug', ',' order by story ->> 'slug'), '')
  from jsonb_array_elements(answer -> 'stories') as listed(story);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Two All ages seed stories by adult_writer, each with a published chapter: seed01 and a story of
-- the test's own. Only seed01 gets a score above 0; the other gets exactly 0.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at)
values ('00000000-0000-4000-9000-000000000512', '00000000-0000-4000-8000-000000000001',
  'necitita-seed512', 'Necitită', 'ro', (select id from public.categories where slug = 'fiction'),
  'all_ages', now(), now());
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'trnd0001', 1,
   'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000512', '00000000-0000-4000-8000-000000000001', 'trnd0512', 1,
   'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now());
update public.stories set first_published_at = now() - interval '1 hour',
  last_chapter_published_at = now() - interval '1 hour'
where id = '00000000-0000-4000-9000-000000000001';
delete from public.story_scores;
insert into public.story_scores (story_id, score) values
  ('00000000-0000-4000-9000-000000000001', 3.5),
  ('00000000-0000-4000-9000-000000000512', 0);

set local role anon;

select lives_ok(
  $$ select public.browse_stories(list_kind => 'trending') $$,
  'browse_stories() accepts the trending list'
);
select ok(
  position('statia-meteo-seed01' in pg_temp.slugs(public.browse_stories(list_kind => 'trending'))) > 0,
  'a story the job scored above 0 is trending'
);
select ok(
  position('necitita-seed512' in pg_temp.slugs(public.browse_stories(list_kind => 'trending'))) = 0,
  'a story scored exactly 0 is not trending'
);
select is(
  (public.browse_stories(list_kind => 'trending') ->> 'total')::integer,
  1,
  'only the read story is on the trending list'
);
select ok(
  position('necitita-seed512' in pg_temp.slugs(public.browse_stories(list_kind => 'popular'))) > 0,
  'the popular list still holds an unread story'
);

select * from finish();
rollback;
