-- Database tests for titles up to 200 characters (TITLES-1; Robert, 11 Dec 2026, 11:15 UTC: story
-- and chapter titles may be up to 200 characters, spaces included, the Kindle Direct Publishing
-- limit).
-- What it proves:
-- - a writer creates a story with a 200-character title (allowed) but not with 201 (denied);
-- - a language edition takes a 200-character title;
-- - save_chapter_draft() and rename_chapter() take a 200-character chapter title (allowed) and
--   refuse 201 (denied);
-- - the table rules themselves refuse 201 even when no function is in the way.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.labels(rating text) returns jsonb language sql as $$
  select jsonb_build_object('rating', rating, 'ai_disclosure', 'no_ai');
$$;
-- 200 characters with spaces that end in a letter (a trailing space would be trimmed), and 201.
create function pg_temp.title_of(length_wanted integer) returns text language sql as $$
  select repeat('ab ', 66) || case when length_wanted = 200 then 'ab' else 'abc' end;
$$;

select is(char_length(pg_temp.title_of(200)), 200, 'the long test title has 200 characters');

-- 1. Stories and editions.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((public.create_story(pg_temp.title_of(200), 'O poveste.', 'ro', 'fiction', '{}', '{"kind": "automatic"}',
  null, pg_temp.labels('all_ages'))) ->> 'outcome', 'ok', 'allowed: a writer creates a story with a 200-character title');
select throws_ok(format($$ select public.create_story(%L, '', 'ro', 'fiction', '{}', '{"kind": "automatic"}', null, %L::jsonb) $$,
  pg_temp.title_of(201), pg_temp.labels('all_ages')),
  '23514', null, 'denied: a 201-character title is refused');
select is(public.add_story_language('statia-meteo-seed01', 'fr', pg_temp.title_of(200), 'Une grand-mère note le temps.') ->> 'outcome',
  'ok', 'a language edition takes a 200-character title');

-- 2. Chapter titles.
create temporary table the_chapter as
  select (public.create_chapter('statia-meteo-seed01')) ->> 'code' as code;
create function pg_temp.code() returns text language sql as $$ select code from the_chapter $$;
select is((public.save_chapter_draft(pg_temp.code(), pg_temp.title_of(200), 'Text.', 1)) ->> 'status', 'saved',
  'allowed: a draft saves with a 200-character chapter title');
select throws_ok(format($$ select public.save_chapter_draft(%L, %L, 'Text.', 2) $$, pg_temp.code(), pg_temp.title_of(201)),
  '23514', null, 'denied: a 201-character chapter title is refused on save');
select is((public.rename_chapter(pg_temp.code(), pg_temp.title_of(200))) ->> 'outcome', 'ok',
  'allowed: Rename takes a 200-character chapter title');
select throws_ok(format($$ select public.rename_chapter(%L, %L) $$, pg_temp.code(), pg_temp.title_of(201)),
  '23514', null, 'denied: Rename refuses a 201-character chapter title');

-- 3. The table rules on their own.
reset role;
select throws_ok(format($$ update public.stories set title = %L where slug = 'statia-meteo-seed01' $$, pg_temp.title_of(201)),
  '23514', null, 'the stories table refuses a 201-character title');
select throws_ok(format($$ update public.chapters set draft_title = %L where code = %L $$, pg_temp.title_of(201), pg_temp.code()),
  '23514', null, 'the chapters table refuses a 201-character draft title');

select * from finish();
rollback;
