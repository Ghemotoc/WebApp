-- Database tests for the film script layout (S1-E3-25).
-- What it proves:
-- - a new chapter of a story in the Screenplays genre starts as a script;
-- - a story that already writes plays keeps writing plays, and a Plays story stays a play;
-- - a poem stays a poem, whatever the genre;
-- - the writer can change a chapter to a script and back without touching the words, and
--   another member can't.
-- No new table or policy: chapters' policies are tested elsewhere.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, another member).
-- Test data: chapters inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

-- Inserts a chapter of one of the two seed stories, as the editor's "New chapter" does.
create function pg_temp.new_chapter(story_number integer, chapter_code text, place integer)
returns void language sql as $$
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body)
  values (('00000000-0000-4000-9000-00000000000' || story_number)::uuid,
    '00000000-0000-4000-8000-000000000001', chapter_code, place, 'Test', 'Cuvinte.');
$$;

update public.stories set category_id = (select id from public.categories where slug = 'plays'),
  genre_slugs = array['screenplays']
where id = '00000000-0000-4000-9000-000000000001';

select pg_temp.new_chapter(1, 'scrnew01', 96);
select is((select layout from public.chapters where code = 'scrnew01'), 'script',
  'a new chapter of a Screenplays story starts as a script');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.set_chapter_layout('scrnew01', 'prose'), 'not_found',
  'another member can''t change the layout of someone else''s script');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_layout('scrnew01', 'prose'), 'ok', 'the writer makes the script prose');
select is(public.set_chapter_layout('scrnew01', 'script'), 'ok', 'and makes it a script again');
select is((select layout || '/' || draft_body || '/' || is_poem::text from public.chapters
  where code = 'scrnew01'), 'script/Cuvinte./false', 'the words are untouched and it is no poem');

select set_config('role', 'postgres', true);
update public.chapters set layout = 'play' where code = 'scrnew01';
select pg_temp.new_chapter(1, 'scrold01', 97);
select is((select layout from public.chapters where code = 'scrold01'), 'play',
  'a Screenplays story that writes plays today goes on writing plays');

update public.stories set category_id = (select id from public.categories where slug = 'plays'),
  genre_slugs = '{}'
where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.new_chapter(2, 'scrpla01', 98);
select is((select layout from public.chapters where code = 'scrpla01'), 'play',
  'a new chapter of a Plays story still starts as a play');

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, is_poem)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
  'scrpoe01', 99, 'Test', 'Cuvinte.', true);
select is((select layout from public.chapters where code = 'scrpoe01'), 'poem',
  'a chapter made as a poem stays a poem in a Screenplays story');

select * from finish();
rollback;
