-- title-by-address.check.sql: proves pg_temp.title_by_address changes only the title of the page at
-- the named address: right page, wrong old title, wrong author, wrong language, no such address,
-- twin page untouched, run twice ("already right"), chapters unchanged, no notification.
-- LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/title-by-address.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
alter table public.classic_works add column if not exists translation_licence_url text;
-- Two twin pages: same title, author and language, different sources.
select pg_temp.load_classic(jsonb_build_object('title', 'Twin Check', 'author', 'Check Author', 'author_died', 1600,
  'language', 'lzh', 'kind', 'novel', 'category', 'fiction', 'rating', 'all_ages', 'blurb', 'A stand-in book.',
  'source_title', 'Check', 'source_url', 'https://example.org/twin-a', 'chapter_total', 1,
  'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'One', 'body', 'First words.', 'kind', 'chapter'))));
select pg_temp.load_classic(jsonb_build_object('title', 'Twin Check Second', 'author', 'Check Author', 'author_died', 1600,
  'language', 'lzh', 'kind', 'novel', 'category', 'fiction', 'rating', 'all_ages', 'blurb', 'A stand-in book.',
  'source_title', 'Check', 'source_url', 'https://example.org/twin-b', 'chapter_total', 1,
  'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'One', 'body', 'Other words.', 'kind', 'chapter'))));
-- The second page takes the same title, as the twins on the site have (oldest page first).
update public.stories set title = 'Twin Check' where title = 'Twin Check Second';
select slug as target from public.stories where title = 'Twin Check' order by created_at limit 1 \gset
select slug as twin from public.stories where title = 'Twin Check' order by created_at desc limit 1 \gset
select set_config('check.twin', :'twin', true);
create temp table before_chapters as select c.* from public.chapters c join public.stories s on s.id = c.story_id where s.title like 'Twin Check%';
select set_config('check.notes_before', count(*)::text, true) from public.notifications;
create function pg_temp.o(slug text, title text, author text, lang text) returns jsonb language sql as $$
  select jsonb_build_object('slug', slug, 'title', title, 'author', author, 'language', lang, 'to', 'Twin Check (edition B)', 'reason', 'check') $$;
create function pg_temp.refused(o jsonb) returns text language plpgsql as $$
begin perform pg_temp.title_by_address(o); raise exception 'FAILED: % was not refused', o;
exception when others then if sqlerrm not like 'title_by_address refused:%' then raise; end if; return 'ok: ' || sqlerrm; end $$;
select pg_temp.refused(pg_temp.o('no-such-address', 'Twin Check', 'Check Author', 'lzh'));
select pg_temp.refused(pg_temp.o(:'twin', 'Another Title', 'Check Author', 'lzh'));
select pg_temp.refused(pg_temp.o(:'twin', 'Twin Check', 'Someone Else', 'lzh'));
select pg_temp.refused(pg_temp.o(:'twin', 'Twin Check', 'Check Author', 'zh'));
do $$ begin if (select count(*) from public.stories where title = 'Twin Check') <> 2 then raise exception 'FAILED: a refused line changed a title'; end if; end $$;
-- right page
select pg_temp.title_by_address(pg_temp.o(:'twin', 'Twin Check', 'Check Author', 'lzh'));
do $$ begin
  if (select title from public.stories where slug = current_setting('check.twin')) <> 'Twin Check (edition B)' then raise exception 'FAILED: right page not changed'; end if;
  if (select count(*) from public.stories where title = 'Twin Check') <> 1 then raise exception 'FAILED: the other twin changed'; end if;
end $$;
-- run twice: already right, one audit row
select pg_temp.title_by_address(pg_temp.o(:'twin', 'Twin Check', 'Check Author', 'lzh'));
do $$ begin
  if (select count(*) from public.audit_log where reason = 'Title corrected by address: check') <> 1 then raise exception 'FAILED: one audit row expected'; end if;
  if (select slug from public.stories where title = 'Twin Check (edition B)') <> current_setting('check.twin') then raise exception 'FAILED: address changed'; end if;
end $$;
-- chapters unchanged, no notification
do $$ begin
  if exists (select 1 from before_chapters b join public.chapters c using (id)
             where (c.position, c.status, c.published_body, c.published_title, c.word_count) is distinct from (b.position, b.status, b.published_body, b.published_title, b.word_count))
  then raise exception 'FAILED: a chapter changed'; end if;
  if (select count(*) from public.notifications) <> current_setting('check.notes_before')::bigint then raise exception 'FAILED: a notification was sent'; end if;
end $$;
\echo 'Every check passed.'
rollback;
