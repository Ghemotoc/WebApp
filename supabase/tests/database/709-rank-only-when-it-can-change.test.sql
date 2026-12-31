-- Database tests: the writer's rank is worked out again only when it can change (S1-E1-25).
-- What it proves:
-- - the nightly cleaning erases a deleted book with 40 chapters, and single deleted chapters, without
--   working the rank out;
-- - the same holds when the chapters of a deleted book were left published;
-- - the classics loader's switch covers deleting a story too, not only its chapters;
-- - a member who deletes or restores a story, or loses a live chapter, has the right rank at once.
-- How it sees the work: a made-up chapter count (777) is put in the saved rank; working it out overwrites it.
-- Not here: that a session from the API can't use the switch. A test runs as one database user, so that
--   was checked by hand as "authenticator" (S1-E1-25, night plan of 28 Dec 2026).
-- Persona: adult_writer (…01). No table or policy is added. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

-- Adds a story with published chapters; the number names it.
create function pg_temp.book(number integer, chapters integer) returns uuid language plpgsql as $$
declare
  story uuid := ('70900000-0000-4000-9000-' || lpad(number::text, 12, '0'))::uuid;
begin
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at)
  values (story, '00000000-0000-4000-8000-000000000001', 'rank-709-' || number, 'Rank', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now());
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  select story, '00000000-0000-4000-8000-000000000001', 'r' || number || lpad(step::text, 6, '0'), step,
    'Chapter', 'x', 10, 'published', 'Chapter', 'Text.', 10, now()
  from generate_series(1, chapters) as step;
  return story;
end;
$$;
-- The writer's saved chapter count; 0 when nothing counts, because the row is then taken away.
create function pg_temp.saved_count() returns integer language sql as $$
  select coalesce((select chapter_count from public.writer_ranks
                   where user_id = '00000000-0000-4000-8000-000000000001'), 0);
$$;
-- Puts the made-up count in place.
create function pg_temp.mark() returns void language sql as $$
  update public.writer_ranks set chapter_count = 777 where user_id = '00000000-0000-4000-8000-000000000001';
$$;

create temporary table books as
select pg_temp.book(1, 40) as whole, pg_temp.book(2, 3) as half, pg_temp.book(3, 5) as kept;
create temporary table start as select pg_temp.saved_count() as chapters;

/* ---------- 1. The nightly cleaning ---------- */

-- A book deleted 31 days ago with its chapters.
update public.stories set deleted_at = now() - interval '31 days' where id = (select whole from books);
update public.chapters set deleted_at = now() - interval '31 days' where story_id = (select whole from books);
select pg_temp.mark();
select is(public.purge_deleted_stories(), 1, 'the cleaning erases the book');
select is((select count(*)::integer from public.chapters where story_id = (select whole from books)), 0,
  'and its 40 chapters');
select is(pg_temp.saved_count(), 777, 'without working the rank out');

-- A book deleted 31 days ago whose chapters are still published.
update public.stories set deleted_at = now() - interval '31 days' where id = (select half from books);
select pg_temp.mark();
select is(public.purge_deleted_stories(), 1, 'the cleaning erases a book whose chapters were left published');
select is(pg_temp.saved_count(), 777, 'without working the rank out');

-- One chapter of a live book, deleted 31 days ago.
update public.chapters set deleted_at = now() - interval '31 days'
where story_id = (select kept from books) and position = 5;
select pg_temp.mark();
select is(public.purge_deleted_chapters(), 1, 'the cleaning erases one deleted chapter of a live book');
select is(pg_temp.saved_count(), 777, 'without working the rank out');

/* ---------- 2. The classics loader ---------- */

select set_config('classics.skip_writer_rank', 'on', true);
update public.stories set deleted_at = now() where id = (select kept from books);
select is(pg_temp.saved_count(), 777, 'with the loader''s switch on, deleting a story doesn''t work the rank out');
update public.stories set deleted_at = null where id = (select kept from books);
select is(pg_temp.saved_count(), 777, 'nor does restoring one');
select set_config('classics.skip_writer_rank', 'off', true);

/* ---------- 3. A member, as before ---------- */

update public.stories set deleted_at = now() where id = (select kept from books);
select is(pg_temp.saved_count(), (select chapters - 48 from start), 'deleting a story takes its chapters off the rank');
update public.stories set deleted_at = null where id = (select kept from books);
select is(pg_temp.saved_count(), (select chapters - 44 from start), 'restoring it puts them back');
update public.chapters set deleted_at = now() where story_id = (select kept from books) and position = 4;
select is(pg_temp.saved_count(), (select chapters - 45 from start), 'deleting a chapter takes it off');
update public.chapters set deleted_at = null where story_id = (select kept from books) and position = 4;
select is(pg_temp.saved_count(), (select chapters - 44 from start), 'restoring it puts it back');
delete from public.chapters where story_id = (select kept from books) and position = 4;
select is(pg_temp.saved_count(), (select chapters - 45 from start), 'erasing a live chapter takes it off');

/* ---------- 4. Who may call the new function ---------- */

select ok(not has_function_privilege('anon', 'public.writer_rank_refresh_is_skipped()', 'execute'),
  'visitors can''t call the function that reads the switch');
select ok(not has_function_privilege('authenticated', 'public.writer_rank_refresh_is_skipped()', 'execute'),
  'nor can members');

select * from finish();
rollback;
