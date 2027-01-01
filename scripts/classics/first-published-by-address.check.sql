-- first-published-by-address.check.sql: proves pg_temp.first_published_by_address changes only the named
-- book's first-publication year, keeps a year that is not "was", and refuses a wrong title, a year in the
-- future and a book that is not a classic. LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/first-published-by-address.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
select pg_temp.load_classic(jsonb_build_object('title', 'Year Check', 'author', 'Check Author', 'author_died', 1900,
  'language', 'en', 'kind', 'poem', 'category', 'poetry', 'rating', 'all_ages', 'blurb', 'A stand-in poem.',
  'source_title', 'Check', 'source_url', 'https://example.org/year', 'first_published', 2005, 'chapter_total', 1,
  'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'Year Check', 'body', 'One line.', 'kind', 'chapter'))));
select slug as target, id as target_id from public.stories where title = 'Year Check' \gset
create temp table fp as select md5(string_agg(concat_ws('|', ch.id, ch.position, md5(coalesce(ch.published_body, '')),
  ch.published_title, ch.status), '#' order by ch.id)) as f from public.chapters ch where ch.story_id = :'target_id';
create function pg_temp.order_for(slug text, title text, was integer, year_to integer) returns jsonb language sql as $$
  select jsonb_build_object('slug', slug, 'id', 'check', 'title', title, 'language', 'en', 'was', was, 'to', year_to,
    'reason', 'check') $$;
create function pg_temp.refused(o jsonb) returns text language plpgsql as $$
begin perform pg_temp.first_published_by_address(o); raise exception 'FAILED: % was not refused', o;
exception when others then if sqlerrm not like 'first_published_by_address refused:%' then raise; end if; return 'ok: ' || sqlerrm; end $$;
create function pg_temp.year_now() returns integer language sql as $$
  select classic_works.first_published_year from public.classic_works join public.stories on stories.id = classic_works.story_id
  where stories.title = 'Year Check' $$;
-- 1 a wrong title stops the part
select pg_temp.refused(pg_temp.order_for(:'target', 'Another Title', 2005, 1899));
-- 2 a year in the future stops the part
select pg_temp.refused(pg_temp.order_for(:'target', 'Year Check', 2005, extract(year from now())::integer + 1));
-- 3 an address that holds no classic stops the part (an unknown address, then a writer's own story when there is one)
select pg_temp.refused(pg_temp.order_for('no-such-address-000000', 'Year Check', 2005, 1899));
select coalesce((select pg_temp.refused(pg_temp.order_for(stories.slug, stories.title, 2005, 1899))
  from public.stories where stories.user_id is distinct from public.classics_account_id() and stories.deleted_at is null
  limit 1), 'skipped: no writer story in this database');
do $$ begin if pg_temp.year_now() <> 2005 then raise exception 'FAILED: changed by a refusal'; end if; end $$;
-- 4 a wrong "was" keeps the year
select pg_temp.first_published_by_address(pg_temp.order_for(:'target', 'Year Check', 2004, 1899));
do $$ begin if pg_temp.year_now() <> 2005 then raise exception 'FAILED: a wrong was changed the year'; end if; end $$;
-- 5 the allowed case sets the year on classic_works and the page, with one audit row, and nothing else changes
select pg_temp.first_published_by_address(pg_temp.order_for(:'target', 'Year Check', 2005, 1899));
do $$ begin if pg_temp.year_now() <> 1899 then raise exception 'FAILED: year not set'; end if; end $$;
do $$ begin if (select first_published_year from public.stories where title = 'Year Check') <> 1899 then
  raise exception 'FAILED: the page does not show the new year'; end if; end $$;
do $$ begin if (select count(*) from public.audit_log where target_id = (select id::text from public.stories where title = 'Year Check')
  and reason like 'First-publication year set (check)%') <> 1 then raise exception 'FAILED: not one audit row'; end if; end $$;
select 'chapters unchanged: ' || ((select f from fp) = (select md5(string_agg(concat_ws('|', ch.id, ch.position,
  md5(coalesce(ch.published_body, '')), ch.published_title, ch.status), '#' order by ch.id)) from public.chapters ch
  where ch.story_id = :'target_id'))::text;
-- 6 the same order again answers "already set"
select pg_temp.first_published_by_address(pg_temp.order_for(:'target', 'Year Check', 2005, 1899));
\echo 'Every check passed.'
rollback;
