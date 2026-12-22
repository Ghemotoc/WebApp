-- Database tests for the translator in a story's link preview (FOOTER-SEO-1, part 3; Robert,
-- 19 Dec 2026: a page's title names the work, its writer and, for a translation, its translator).
-- What it proves, as a signed-out visitor calling get_link_preview():
-- - a translated classic's preview names its translator, on the story page and on a chapter;
-- - a classic in its original language and a member's story have none;
-- - a preview a visitor may not have stays null, translator or not.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;

-- adult_writer's two seed stories, each with one published chapter: seed01 becomes a classic
-- translated by Ana Vlad, seed02 stays the writer's own.
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000001', 'Ion Creangă', 1889);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'credit01', 1,
   'Unu', 'x', 3, 'published', 'Unu', 'Primul capitol aici.', 3, now()),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'credit02', 1,
   'One', 'x', 3, 'published', 'One', 'The first chapter here.', 3, now());
update public.stories set classic_author_id = '00000000-0000-4000-9400-000000000001',
  first_published_at = now() where id = '00000000-0000-4000-9000-000000000001';
update public.stories set first_published_at = now() where id = '00000000-0000-4000-9000-000000000002';
insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
  translator_name, added_by_user_id)
values ('00000000-0000-4000-9000-000000000001', 'short_story', 'en', 'Wikisource',
  'https://ro.wikisource.org/wiki/Test', 'Ana Vlad', '00000000-0000-4000-8000-000000000008');

select pg_temp.sign_out();

-- 1. A translated classic.
select is(public.get_link_preview('statia-meteo-seed01') -> 'writer' ->> 'translator_name', 'Ana Vlad',
  'a translated classic''s story page names its translator');
select is(public.get_link_preview('statia-meteo-seed01', 'credit01') -> 'writer' ->> 'translator_name',
  'Ana Vlad', 'and so does its chapter');

-- 2. A member's story.
select is(public.get_link_preview('the-girl-who-fixed-radios-seed02') -> 'writer' -> 'translator_name',
  'null'::jsonb, 'a member''s story has no translator');

-- 3. A classic in its original language, and one a visitor may not see.
reset role;
update public.classic_works set translator_name = null
where story_id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_out();
select is(public.get_link_preview('statia-meteo-seed01') -> 'writer' -> 'translator_name', 'null'::jsonb,
  'a classic in its original language has none');
reset role;
update public.stories set visibility = 'private' where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_out();
select is(public.get_link_preview('statia-meteo-seed01'), null,
  'and a private story has no preview at all');

select * from finish();
rollback;
