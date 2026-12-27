-- chapter-title-by-address.check.sql: proves pg_temp.chapter_title_by_address changes only the named
-- chapter titles of the named classic: right, already right, wrong "from", wrong book, body unchanged,
-- no notification. LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/chapter-title-by-address.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
-- The open-licence column comes from a migration this checkout may not have yet (rolled back with the rest).
alter table public.classic_works add column if not exists translation_licence_url text;
select pg_temp.load_classic(jsonb_build_object('title', 'Title Check', 'author', 'Check Author', 'author_died', 1600,
  'language', 'en', 'kind', 'novel', 'category', 'fiction', 'rating', 'all_ages', 'blurb', 'A stand-in book.',
  'source_title', 'Check', 'source_url', 'https://example.org/titles', 'chapter_total', 2,
  'chapters', jsonb_build_array(
    jsonb_build_object('position', 1, 'title', 'Text', 'body', 'First words.', 'kind', 'chapter'),
    jsonb_build_object('position', 2, 'title', 'BELLUCCIA[100]', 'body', 'Second words.', 'kind', 'chapter'))));
select slug as target, id as target_id from public.stories where title = 'Title Check' \gset
create temp table before_rows as select id, position, status, published_body, draft_body, word_count,
  published_word_count, first_published_at, last_published_at from public.chapters where story_id = :'target_id';
select set_config('check.notes_before', count(*)::text, true) from public.notifications;
create function pg_temp.order_for(slug text, title text, lang text, rows jsonb) returns jsonb language sql as $$
  select jsonb_build_object('slug', slug, 'title', title, 'language', lang, 'chapters', rows, 'reason', 'check') $$;
create function pg_temp.refused(o jsonb) returns text language plpgsql as $$
begin perform pg_temp.chapter_title_by_address(o); raise exception 'FAILED: % was not refused', o;
exception when others then if sqlerrm not like 'chapter_title_by_address refused:%' then raise; end if; return 'ok: ' || sqlerrm; end $$;
-- wrong book: address, title, language
select pg_temp.refused(pg_temp.order_for('no-such-address', 'Title Check', 'en', '[{"number":1,"from":"Text","to":"Title Check"}]'));
select pg_temp.refused(pg_temp.order_for(:'target', 'Another Title', 'en', '[{"number":1,"from":"Text","to":"Title Check"}]'));
select pg_temp.refused(pg_temp.order_for(:'target', 'Title Check', 'fr', '[{"number":1,"from":"Text","to":"Title Check"}]'));
-- right and wrong "from" in one line: the right row changes, the wrong one is refused and printed
select pg_temp.chapter_title_by_address(pg_temp.order_for(:'target', 'Title Check', 'en',
  '[{"number":1,"from":"Text","to":"Title Check"},{"number":2,"from":"Belluccia[100]","to":"Belluccia"},{"number":9,"from":"x","to":"y"}]'));
do $$ begin
  if (select published_title || '/' || draft_title from public.chapters c join public.stories s on s.id = c.story_id
      where s.title = 'Title Check' and c.position = 1) <> 'Title Check/Title Check' then raise exception 'FAILED: right row not changed'; end if;
  if (select published_title from public.chapters c join public.stories s on s.id = c.story_id
      where s.title = 'Title Check' and c.position = 2) <> 'BELLUCCIA[100]' then raise exception 'FAILED: wrong from changed a title'; end if;
end $$;
-- already right, then the second row right
select pg_temp.chapter_title_by_address(pg_temp.order_for(:'target', 'Title Check', 'en',
  '[{"number":1,"from":"Text","to":"Title Check"},{"number":2,"from":"BELLUCCIA[100]","to":"Belluccia"}]'));
do $$ begin
  if (select published_title from public.chapters c join public.stories s on s.id = c.story_id
      where s.title = 'Title Check' and c.position = 2) <> 'Belluccia' then raise exception 'FAILED: second row not changed'; end if;
  if (select count(*) from public.audit_log where reason = 'Chapter titles corrected: check') <> 2 then raise exception 'FAILED: one audit row per changed call expected'; end if;
end $$;
-- body, number, status, counts and dates unchanged
do $$ begin
  if exists (select 1 from before_rows b join public.chapters c using (id)
             where (c.position, c.status, c.published_body, c.draft_body, c.word_count, c.published_word_count, c.first_published_at, c.last_published_at)
               is distinct from (b.position, b.status, b.published_body, b.draft_body, b.word_count, b.published_word_count, b.first_published_at, b.last_published_at))
  then raise exception 'FAILED: something besides the titles changed'; end if;
end $$;
-- no notification
do $$ begin if (select count(*) from public.notifications) <> current_setting('check.notes_before')::bigint then raise exception 'FAILED: a notification was sent'; end if; end $$;
\echo 'Every check passed.'
rollback;
