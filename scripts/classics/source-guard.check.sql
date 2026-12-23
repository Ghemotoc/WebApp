-- source-guard.check.sql: proves Step 3l refuses to write a book from another source over a live
-- page, and still lets the same source (or a chosen swap) through. LOCAL Supabase only:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/source-guard.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
create function pg_temp.book(src text, body text, extra jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object('id', 'check-guard', 'title', 'Guard Check', 'author', 'Guard Author', 'author_died', 1700,
    'language', 'en', 'kind', 'novel', 'category', 'fiction', 'rating', 'all_ages', 'blurb', 'A stand-in.',
    'source_title', 'Check', 'source_url', src, 'chapter_total', 1,
    'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'One', 'body', body, 'kind', 'chapter'))) || extra $$;
create function pg_temp.live_body() returns text language sql as $$
  select chapters.published_body from public.chapters join public.stories on stories.id = chapters.story_id
  where stories.title = 'Guard Check' and chapters.deleted_at is null order by chapters.position limit 1 $$;
create function pg_temp.expect(ok boolean, what text) returns text language plpgsql as $$
begin if not ok then raise exception 'FAILED: %', what; end if; return 'ok: ' || what; end $$;
select pg_temp.load_classic(pg_temp.book('https://example.org/a', 'Text from source A.'));
select pg_temp.expect(pg_temp.live_body() like '%source A%', 'first load makes the page');
select pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.'));
select pg_temp.expect(pg_temp.live_body() like '%source A%', 'another source is refused, the page keeps its text');
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.')) like '%NOT loaded%', 'the answer says NOT loaded');
select pg_temp.load_classic(pg_temp.book('http://www.example.org/a/', 'Text from source A, corrected.'));
select pg_temp.expect(pg_temp.live_body() like '%corrected%', 'the same source written another way goes through');
select pg_temp.load_classic(pg_temp.book('https://example.org/moved', 'Text from the moved page.', '{"same_source_as": ["https://example.org/a"]}'));
select pg_temp.expect(pg_temp.live_body() like '%moved page%', 'a moved source named in same_source_as goes through');
select pg_temp.load_classic(pg_temp.book('https://example.org/c', 'Text from source C.', '{"replaces_source": ["https://example.org/a"]}'));
select pg_temp.expect(pg_temp.live_body() like '%source C%', 'a swap named in replaces_source goes through');
select pg_temp.expect((select count(*) from public.stories where title = 'Guard Check' and deleted_at is null) = 1, 'still one page');
\echo 'Every check passed.'
rollback;
