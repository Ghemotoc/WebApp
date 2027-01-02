-- Database tests for the genres Song lyrics (S1-E3-27) and Audio drama (S1-E3-26).
-- What it proves:
-- - both genres stand at the end of their group, open to every reader, named in ten languages;
-- - a writer can give a story each genre;
-- - a new chapter starts as a poem in a Song lyrics story and as a play in an Audio drama one,
--   also when the story's form is Fiction;
-- - a chapter that exists keeps its layout when the genre changes, and other genres change nothing.
-- No new table or policy: genres_select_public is tested in 420-genres.
-- Personas: adult_writer (…01, the seed stories' writer).
-- Test data: chapters inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- Inserts a chapter of the first seed story, as the editor's "New chapter" does, and says how it
-- starts.
create function pg_temp.start_of_chapter(chapter_code text, place integer)
returns text language sql as $$
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body)
  values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
    chapter_code, place, 'Test', 'Cuvinte.')
  returning layout;
$$;

select results_eq(
  $$ select slug, group_key, minimum_rating::text from public.genres
     where slug in ('song_lyrics', 'audio_drama') order by slug $$,
  $$ values ('audio_drama', 'drama', 'all_ages'), ('song_lyrics', 'poetry', 'all_ages') $$,
  'Song lyrics is a Poetry genre and Audio drama a Drama genre, both for every reader');
select is((select count(*)::integer from public.genres, jsonb_object_keys(genres.names)
           where slug in ('song_lyrics', 'audio_drama')), 16,
  'each has a name in the eight languages beside English and Romanian');
select is((select array_agg(slug order by group_key) from public.genres as last_one
           where group_key in ('drama', 'poetry')
             and position = (select max(position) from public.genres
                             where genres.group_key = last_one.group_key)),
  array['audio_drama', 'song_lyrics'], 'each stands last in its group');

-- The seed story is Fiction: the genre alone decides.
update public.stories set category_id = (select id from public.categories where slug = 'fiction'),
  genre_slugs = array['song_lyrics']
where id = '00000000-0000-4000-9000-000000000001';
select is(pg_temp.start_of_chapter('sngnew01', 90), 'poem',
  'a new chapter of a Song lyrics story starts as a poem');
select is((select is_poem from public.chapters where code = 'sngnew01'), true,
  'and the older column says poem too');

update public.stories set genre_slugs = array['audio_drama']
where id = '00000000-0000-4000-9000-000000000001';
select is(pg_temp.start_of_chapter('audnew01', 91), 'play',
  'a new chapter of an Audio drama starts as a play');
select is((select layout from public.chapters where code = 'sngnew01'), 'poem',
  'a chapter that exists keeps its layout when the genre changes');

update public.stories set genre_slugs = array['mystery']
where id = '00000000-0000-4000-9000-000000000001';
select is(pg_temp.start_of_chapter('mysnew01', 92), 'prose',
  'a new chapter of a story in another genre still starts as prose');

select * from finish();
rollback;
