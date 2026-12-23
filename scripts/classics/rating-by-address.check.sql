-- rating-by-address.check.sql: proves pg_temp.rating_by_address changes only the named book's rating
-- and refuses a wrong address, title or rating. LOCAL Supabase only, from the repository root:
--   psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f scripts/classics/rating-by-address.check.sql
-- One transaction, rolled back at the end. Never on staging or production.
\set ON_ERROR_STOP on
begin;
\i scripts/classics/load-classic.sql
select pg_temp.load_classic(jsonb_build_object('title', 'Rating Check', 'author', 'Check Author', 'author_died', 1600,
  'language', 'lzh', 'kind', 'poem', 'category', 'poetry', 'rating', '16_plus', 'blurb', 'A stand-in poem.',
  'source_title', 'Check', 'source_url', 'https://example.org/rating', 'chapter_total', 1,
  'chapters', jsonb_build_array(jsonb_build_object('position', 1, 'title', 'Rating Check', 'body', 'One line.', 'kind', 'chapter'))));
select slug as target from public.stories where title = 'Rating Check' \gset
create function pg_temp.order_for(slug text, title text, from_rating text) returns jsonb language sql as $$
  select jsonb_build_object('slug', slug, 'title', title, 'from', from_rating, 'to', '13_plus', 'reason', 'check') $$;
create function pg_temp.refused(o jsonb) returns text language plpgsql as $$
begin perform pg_temp.rating_by_address(o); raise exception 'FAILED: % was not refused', o;
exception when others then if sqlerrm not like 'rating_by_address refused:%' then raise; end if; return 'ok: ' || sqlerrm; end $$;
select pg_temp.refused(pg_temp.order_for('no-such-address', 'Rating Check', '16_plus'));
select pg_temp.refused(pg_temp.order_for(:'target', 'Another Title', '16_plus'));
select pg_temp.refused(pg_temp.order_for(:'target', 'Rating Check', '18_plus'));
do $$ begin if (select rating::text from public.stories where title = 'Rating Check') <> '16_plus' then raise exception 'FAILED: changed by a refusal'; end if; end $$;
select pg_temp.rating_by_address(pg_temp.order_for(:'target', 'Rating Check', '16_plus'));
select pg_temp.rating_by_address(pg_temp.order_for(:'target', 'Rating Check', '16_plus'));
do $$ begin if (select rating::text from public.stories where title = 'Rating Check') <> '13_plus' then raise exception 'FAILED: rating not changed'; end if; end $$;
\echo 'Every check passed.'
rollback;
