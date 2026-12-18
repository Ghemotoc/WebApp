-- Database tests for the mood filter (MOODS-2; Robert, 17 Dec 2026: "implement all other
-- proposals", proposal 3 of the genres and tags doc).
-- What it proves:
-- - browse_stories(mood_slug => …) keeps only stories whose writer ticked that mood;
-- - without a mood the list is the same as before (every existing caller is unchanged);
-- - a mood nobody ticked gives an empty list, not an error.
-- Personas: adult_writer (…01, writer of seed01 and seed02); the reader is a signed-out visitor.
-- Test data: a published chapter on seed01 and seed02, seed01 marked sad; every change is
-- rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- One published chapter on each of adult_writer's seed stories, so the lists hold them.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'mfil0001', 1,
   'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'mfil0002', 1,
   'One', 'x', 1, 'published', 'One', 'Text.', 1, now());
update public.stories set mood_slugs = array['sad', 'hopeful']
 where id = '00000000-0000-4000-9000-000000000001';
update public.stories set mood_slugs = array['funny']
 where id = '00000000-0000-4000-9000-000000000002';

-- The two seed stories' addresses, read before signing out (a visitor reads stories only through
-- the list functions).
create temporary table seed_slugs on commit drop as
  select id, slug from public.stories
  where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');
grant select on seed_slugs to anon, authenticated;

-- The slugs on one page of a list, as a sorted array, so a test reads it in one line.
create function pg_temp.slugs_of(page jsonb) returns text[] language sql as $$
  select coalesce(array_agg(card ->> 'slug' order by card ->> 'slug'), '{}')
  from jsonb_array_elements(page -> 'stories') as card
  where card ->> 'slug' in (select slug from seed_slugs);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

select pg_temp.sign_out();

select is(
  pg_temp.slugs_of(public.browse_stories('updated', page_size => 100, mood_slug => 'sad')),
  (select array_agg(slug) from seed_slugs where id = '00000000-0000-4000-9000-000000000001'),
  'the sad filter keeps the story marked sad and leaves out the funny one');
select is(
  pg_temp.slugs_of(public.browse_stories('updated', page_size => 100, mood_slug => 'funny')),
  (select array_agg(slug) from seed_slugs where id = '00000000-0000-4000-9000-000000000002'),
  'the funny filter keeps only the funny story');
select is(
  cardinality(pg_temp.slugs_of(public.browse_stories('updated', page_size => 100))),
  2, 'without a mood both stories are on the list, as before');
select is(
  (public.browse_stories('updated', page_size => 100, mood_slug => 'scary') ->> 'total')::integer,
  0, 'a mood nobody ticked gives an empty list, not an error');

select * from finish();
rollback;
