-- classic-versions.check.sql: proves that a classic loaded by pg_temp.load_classic keeps no saved
-- version of its text (SPACE-1, 23 Dec 2026), and that everything that reads or writes versions
-- still works for such a classic: the staff typo fix, the History list, a repair pack and the undo
-- of a hidden copy (the last one is copy-by-address.check.sql, run it too).
-- It also compares pg_temp.publish_classic_chapter with public.chapter_publish_now, step for step,
-- so a later change to the site's publish step shows up here before the next load.
-- Who runs it: a person, on the LOCAL Supabase only (supabase start, with the seed), from the
-- repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/classic-versions.check.sql
-- It runs inside one transaction and rolls it back at the end, so it leaves nothing behind.
-- Never on staging or production. It stops at the first wrong answer.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql

create function pg_temp.expect(got text, wanted text, what text) returns text language plpgsql as $$
begin
  if got is distinct from wanted and (got is null or got not like wanted) then
    raise exception 'FAILED: %: wanted %, got %', what, wanted, got;
  end if;
  return 'ok: ' || what;
end;
$$;

-- 1. The loader's publish step is chapter_publish_now() without the version, nothing more or less.
create function pg_temp.body_of(code text) returns text language sql as $$
  select regexp_replace(regexp_replace(regexp_replace(code, '--[^\n]*', '', 'g'),
    'insert into public\.chapter_revisions[^;]*;', '', 'gi'), '\s+', ' ', 'g')
$$;
select pg_temp.expect(
  btrim(pg_temp.body_of(substring(pg_get_functiondef('pg_temp.publish_classic_chapter(public.chapters)'::regprocedure) from 'declare.*end;'))),
  btrim(pg_temp.body_of(substring(pg_get_functiondef('public.chapter_publish_now(public.chapters)'::regprocedure) from 'declare.*end;'))),
  'the loader publishes exactly as chapter_publish_now(), minus the saved version');

-- 2. A new classic: three chapters, all live, no saved version, the same story fields and jobs.
create function pg_temp.book(second_body text) returns jsonb language sql as $$
  select jsonb_build_object('title', 'Version Check Book', 'author', 'Version Check Author', 'author_died', 1800,
    'language', 'en', 'kind', 'essay', 'category', 'nonfiction_essays', 'rating', '13_plus', 'first_published', 1790,
    'blurb', 'A stand-in book for the version check.', 'source_title', 'Check edition',
    'source_url', 'https://example.org/version-check', 'chapter_total', 3,
    'chapters', jsonb_build_array(
      jsonb_build_object('position', 1, 'title', 'Part 1', 'body', 'The first part, word for word, as the source has it.', 'kind', 'chapter'),
      jsonb_build_object('position', 2, 'title', 'Part 2', 'body', second_body, 'kind', 'chapter'),
      jsonb_build_object('position', 3, 'title', 'Part 3', 'body', 'The third part, word for word, as the source has it.', 'kind', 'chapter')))
$$;
select count(*) as jobs_before from public.jobs where kind = 'chapter_published' \gset
select pg_temp.load_classic(pg_temp.book('The second part, word for word, as the source has it.'));
select stories.id as story, stories.user_id as owner from public.stories where stories.title = 'Version Check Book' \gset

select pg_temp.expect((select count(*)::text from public.chapters where story_id = :'story' and status = 'published'), '3', 'three chapters live');
select pg_temp.expect((select count(*)::text from public.chapter_revisions join public.chapters on chapters.id = chapter_revisions.chapter_id
  where chapters.story_id = :'story'), '0', 'no saved version');
select pg_temp.expect((select count(*)::text from public.chapters where story_id = :'story'
  and published_body = draft_body and published_title = draft_title and published_word_count = word_count
  and first_published_at is not null and last_published_at is not null and scheduled_for is null and unpublished_at is null), '3',
  'every chapter has its published text, words and dates');
select pg_temp.expect((select completion_status || '/' || (first_published_at is not null) || '/' || (last_chapter_published_at is not null)
  from public.stories where id = :'story'), 'completed/true/true', 'the story is Completed and dated');
select pg_temp.expect(((select count(*) from public.jobs where kind = 'chapter_published') - :jobs_before)::text, '3',
  'one chapter_published job per chapter');

-- 3. The History list works with nothing saved: the owner sees an empty list, not an error.
select set_config('request.jwt.claims', json_build_object('sub', :'owner', 'role', 'authenticated')::text, true);
select pg_temp.expect(public.my_chapter_versions((select code from public.chapters where story_id = :'story' and position = 2)) ->> 'outcome',
  'ok', 'History opens for a classic with no saved version');
select pg_temp.expect(public.my_chapter_versions((select code from public.chapters where story_id = :'story' and position = 2)) ->> 'versions',
  '[]', 'History lists nothing yet');
select set_config('request.jwt.claims', '', true);

-- 4. A repair pack still corrects a live chapter, and keeps its own "edited" version.
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('The second part, word for word, as the source has it, repaired.')),
  '%1 repaired%', 'a repair pack corrects the chapter');
select pg_temp.expect((select published_body from public.chapters where story_id = :'story' and position = 2),
  'The second part, word for word, as the source has it, repaired.', 'the live text is the repaired one');
select pg_temp.expect((select string_agg(reason::text, ',') from public.chapter_revisions join public.chapters on chapters.id = chapter_revisions.chapter_id
  where chapters.story_id = :'story'), 'edited', 'the repair keeps one edited version');

-- 5. The staff typo fix still works on a classic with no "published" version.
select staff_user from (values ('00000000-0000-4000-8000-000000000009'::uuid)) as given(staff_user) \gset
select set_config('request.jwt.claims', json_build_object('sub', :'staff_user', 'role', 'authenticated',
  'email', (select email from auth.users where id = :'staff_user'), 'aal', 'aal2')::text, true);
select public.staff_may('classics', 'act') as staff_ok \gset
\if :staff_ok
  select pg_temp.expect(public.admin_fix_classic_typo((select code from public.chapters where story_id = :'story' and position = 1),
    'The first part, word for word, as the source had it.', 'Check: one word') ->> 'fixes', '1', 'the typo fix goes live and is counted');
  select pg_temp.expect((select published_body from public.chapters where story_id = :'story' and position = 1),
    'The first part, word for word, as the source had it.', 'the fixed text is live');
\else
  \echo 'NOT CHECKED: the seed staff account has no staff session here, so the typo fix was not run'
\endif
select set_config('request.jwt.claims', '', true);

\echo 'Every check passed.'
rollback;
