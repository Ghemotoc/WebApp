-- Database test: a story page's search words come from its labels (STORYLABELS-1; migration
-- 20270205101223_storylabels1_story_page_words; Robert, 17 Dec 2026, proposal 5 of the genres and
-- tags doc).
-- Covers: the page names the story's first genre in the story's language (Romanian for a
-- Romanian story, English otherwise), and falls back to a recommended tag without one; the
-- keywords hold the genres, then the moods, then the tags, each once, at most ten.
-- No policy or table is added, so there is no allowed and denied pair; the reads go through
-- get_link_preview() as a visitor, as the server does.
-- Personas: adult_writer (…01), writer of seed01 (Romanian) and seed02 (English).
-- Test data: a published chapter on both stories; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- Both seed stories published, so they have a preview.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'slab0001', 1,
   'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'slab0002', 1,
   'One', 'x', 1, 'published', 'One', 'Text.', 1, now());
update public.stories set first_published_at = now(), visibility = 'public'
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');

-- seed01 (Romanian): a family saga and a romance, sad and hopeful, with the tag "Romance" too.
update public.stories
set genre_slugs = array['family_saga', 'romance'], mood_slugs = array['sad', 'hopeful']
where id = '00000000-0000-4000-9000-000000000001';
insert into public.story_tags (story_id, tag_id, user_id)
select '00000000-0000-4000-9000-000000000001', tags.id, '00000000-0000-4000-8000-000000000001'
from public.tags where tags.normalised_name = 'romance' and tags.status = 'approved'
on conflict do nothing;
-- seed02 (English): a romance, no mood.
update public.stories set genre_slugs = array['romance'], mood_slugs = '{}'
where id = '00000000-0000-4000-9000-000000000002';

select pg_temp.sign_out();

-- 1. The genre the page names.
select is(public.get_link_preview('statia-meteo-seed01') ->> 'genre', 'Saga de familie',
  'a Romanian story''s page names its first genre in Romanian');
select is(public.get_link_preview('the-girl-who-fixed-radios-seed02') ->> 'genre', 'Romance',
  'an English story''s page names its genre in English');

-- 2. The keywords: genres, then moods, then tags, each once.
select is(
  (select array_agg(name) from jsonb_array_elements_text(
     public.get_link_preview('statia-meteo-seed01') -> 'tags') with ordinality as k(name, n)
   where n <= 4),
  array['Saga de familie', 'Romance', 'Trist', 'Plin de speranță'],
  'the keywords start with the genres, then the moods, in the writer''s order');
select is(
  (select count(*)::integer from jsonb_array_elements_text(
     public.get_link_preview('statia-meteo-seed01') -> 'tags') as k(name)
   where lower(name) = 'romance'),
  1, 'a tag that repeats a genre''s name is listed once');
select ok(
  jsonb_array_length(public.get_link_preview('statia-meteo-seed01') -> 'tags') <= 10,
  'there are at most ten keywords');

-- 3. Without a genre, the first recommended tag stands, as before (CALM-9s).
reset role;
update public.stories set genre_slugs = '{}' where id = '00000000-0000-4000-9000-000000000002';
insert into public.story_tags (story_id, tag_id, user_id)
select '00000000-0000-4000-9000-000000000002', tags.id, '00000000-0000-4000-8000-000000000001'
from public.tags where tags.name = 'Mystery'
on conflict do nothing;
create temporary table first_recommended_tag on commit drop as
  select tags.name from public.story_tags join public.tags on tags.id = story_tags.tag_id
  where story_tags.story_id = '00000000-0000-4000-9000-000000000002'
    and tags.status = 'approved' and tags.is_recommended
  order by story_tags.created_at, tags.name limit 1;
grant select on first_recommended_tag to anon;
select pg_temp.sign_out();
select is(public.get_link_preview('the-girl-who-fixed-radios-seed02') ->> 'genre',
  (select name from first_recommended_tag),
  'a story with no genre still names its first recommended tag');

select * from finish();
rollback;
