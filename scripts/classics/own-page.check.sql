-- own-page.check.sql: proves Step 3k (OWN-PAGE, 23 Dec 2026) gives a book that was written onto
-- another book's page a page of its own, leaves the live page and its text alone, is safe to run
-- twice, and refuses a wrong address or a wrong source. The source guard still refuses a plain load.
-- LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/own-page.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
create function pg_temp.book(src text, body text, extra jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object('id', 'check-own-page', 'title', 'Own Page Check', 'author', 'Own Page Author', 'author_died', 1700,
    'language', 'en', 'kind', 'novel', 'category', 'fiction', 'rating', 'all_ages', 'blurb', 'A stand-in.',
    'source_title', 'Check', 'source_url', src, 'chapter_total', 2,
    'chapters', jsonb_build_array(
      jsonb_build_object('position', 1, 'title', 'One', 'body', body, 'kind', 'chapter'),
      jsonb_build_object('position', 2, 'title', 'Two', 'body', body || ' The second part.', 'kind', 'chapter'))) || extra $$;
create function pg_temp.expect(ok boolean, what text) returns text language plpgsql as $$
begin if not ok then raise exception 'FAILED: %', what; end if; return 'ok: ' || what; end $$;
create function pg_temp.pages() returns bigint language sql as $$
  select count(*) from public.stories where title = 'Own Page Check' and deleted_at is null $$;
create function pg_temp.fingerprint(target text) returns text language sql as $$
  select md5(row_to_json(stories)::text || coalesce((select string_agg(row_to_json(chapters)::text, '|' order by chapters.position)
    from public.chapters where chapters.story_id = stories.id), ''))
  from public.stories where stories.slug = target $$;

-- The live page, made from source A; another book by someone else, for the wrong-address case.
select pg_temp.load_classic(pg_temp.book('https://example.org/a', 'Text from source A.'));
select stories.slug as live from public.stories where title = 'Own Page Check' \gset
select pg_temp.load_classic(pg_temp.book('https://example.org/other', 'Another author''s text.')
  || '{"title": "Own Page Other", "author": "Someone Else"}');
select stories.slug as other from public.stories where title = 'Own Page Other' \gset
select pg_temp.fingerprint(:'live') as before \gset

-- A plain load of book B (source B, same title) is still refused by the guard.
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.')) like '%NOT loaded%',
  'the guard still refuses a plain load from another source');

-- Wrong orders change nothing.
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'live', 'live_source', 'https://example.org/x')))) like '%holds another source%',
  'a wrong live source is refused');
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'other', 'live_source', 'https://example.org/a')))) like '%holds another source%',
  'another book''s page is refused');
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', 'no-such-page-000000', 'live_source', 'https://example.org/a')))) like '%is not a live classic%',
  'an address that does not exist is refused');
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/a', 'Text from source A.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'live', 'live_source', 'https://example.org/a')))) like '%0 chapters added, 0 published, 0 repaired%',
  'the live page''s own book stays on its page and changes nothing');
select pg_temp.expect(pg_temp.pages() = 1, 'still one page after the refusals');
select pg_temp.expect(pg_temp.fingerprint(:'live') = :'before', 'the live page is untouched');

-- The right order: book B gets its own page; the live page keeps its address and text.
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'live', 'live_source', 'https://example.org/a')))) like '%2 chapters added, 2 published%',
  'the lost book gets its own page, all chapters live');
select pg_temp.expect(pg_temp.pages() = 2, 'two pages now');
select pg_temp.expect(pg_temp.fingerprint(:'live') = :'before', 'the live page is still untouched');
select pg_temp.expect((select string_agg(chapters.published_body, '|' order by chapters.position) from public.chapters
  join public.stories on stories.id = chapters.story_id join public.classic_works on classic_works.story_id = stories.id
  where classic_works.source_url = 'https://example.org/b') = 'Text from source B.|Text from source B. The second part.',
  'the new page holds book B''s text');

-- Run twice: the second run finds book B's own page and adds nothing.
select pg_temp.expect(pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'live', 'live_source', 'https://example.org/a')))) like '%0 chapters added, 0 published, 0 repaired%',
  'a second run adds nothing');
select pg_temp.expect(pg_temp.pages() = 2, 'still two pages');
select pg_temp.expect(pg_temp.fingerprint(:'live') = :'before', 'the live page is untouched after the second run');

-- A lost book that already has a page goes on there: no third page.
select pg_temp.load_classic(pg_temp.book('https://example.org/b', 'Text from source B.',
  jsonb_build_object('own_page', jsonb_build_object('from', :'other', 'live_source', 'https://example.org/other'))));
select pg_temp.expect(pg_temp.pages() = 2, 'a book with its own page already gets no other');

\echo 'Every check passed.'
rollback;
