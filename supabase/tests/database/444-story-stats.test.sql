-- Database tests for Story stats (PREMIUM-4; Robert, 30 Nov 2026; boards D22 and D23; CLAUDE.md
-- rule 1).
-- What it proves:
-- - the writer reads their own story's stats (allowed): reads, likes, the change on the period
--   before, the chapters, the hours and where reads came from, all totals with no user ID;
-- - three readers going from chapter 4 to 5 show as "fewer than 5" (null) with no percentage;
-- - 1 to 14 Nov compared with the 14 days before gives the change in percent;
-- - with premium closed a free writer gets the free numbers only: no period before, no rates and
--   no premium section;
-- - another writer, and staff, get not_found; a visitor can't call it; nobody calls the helpers;
-- - a read adds to the hour's and the source's totals, and an unknown source counts as other;
-- - only staff who may view stories read the new totals (policies chapter_reads_by_hour_select_staff
--   and chapter_reads_by_source_select_staff).
-- Personas: adult_writer (…01, seed story …9000-…01), teen_17 (…02), kid_14_ok (…03), teacher
-- (…07), admin (…09), moderator (…10). Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The writer's stats for seed01, 1 to 14 Nov 2026.
create function pg_temp.november() returns jsonb language sql as $$
  select public.story_stats('statia-meteo-seed01', '2026-11-01', '2026-11-14');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Set-up: five published chapters, read in October and November ---------- */

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select '00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
  'stat000' || position, position, 'Capitol ' || position, 'x', 1, 'published',
  'Capitol ' || position, 'Text.', 1, '2026-10-01'
from generate_series(1, 5) as position;
update public.stories set first_published_at = '2026-10-01', last_chapter_published_at = '2026-10-01',
  rating = 'all_ages'
where id = '00000000-0000-4000-9000-000000000001';

-- 40 reads of chapter 1 in 1 to 14 Nov, 20 in the 14 days before.
insert into public.chapter_reads (chapter_id, read_on, total)
select chapters.id, totals.read_on, totals.total
from (values ('2026-11-03'::date, 25), ('2026-11-10'::date, 15), ('2026-10-25'::date, 20))
  as totals(read_on, total)
join public.chapters on chapters.code = 'stat0001';
-- 12 of them on Tuesday 3 Nov at 21:00, Romanian time; 10 from Read and Home.
insert into public.chapter_reads_by_hour (chapter_id, read_on, read_hour, total)
select chapters.id, '2026-11-03', 21, 12 from public.chapters where chapters.code = 'stat0001';
insert into public.chapter_reads_by_source (chapter_id, read_on, read_source, total)
select chapters.id, '2026-11-03', 'discover', 10 from public.chapters where chapters.code = 'stat0001';
-- Six likes of chapter 1 on 5 Nov.
insert into public.chapter_likes (user_id, chapter_id, created_at)
select liker.id::uuid, chapters.id, '2026-11-05 12:00+02'
from (values ('00000000-0000-4000-8000-000000000002'), ('00000000-0000-4000-8000-000000000003'),
  ('00000000-0000-4000-8000-000000000007'), ('00000000-0000-4000-8000-000000000009'),
  ('00000000-0000-4000-8000-000000000010'), ('00000000-0000-4000-8000-000000000011')) as liker(id)
join public.chapters on chapters.code = 'stat0001';
-- Three readers start in November and read on to chapters 4 and 5.
insert into public.reading_positions (user_id, story_id, chapter_id, percent, furthest_percent,
  device_kind, created_at, updated_at)
select reader.id::uuid, chapters.story_id, chapters.id, 100, 100, 'computer',
  '2026-11-05 12:00+02', '2026-11-05 12:00+02'
from (values ('00000000-0000-4000-8000-000000000002'), ('00000000-0000-4000-8000-000000000003'),
  ('00000000-0000-4000-8000-000000000007')) as reader(id)
join public.chapters on chapters.code in ('stat0001', 'stat0004', 'stat0005');

/* ---------- 1. The writer's own stats (allowed) ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.november() ->> 'outcome', 'ok', 'a writer reads their own story''s stats');
select is((pg_temp.november() -> 'totals' -> 'reads' ->> 'now')::integer, 40,
  'reads are the period''s total');
select is((pg_temp.november() -> 'totals' -> 'reads' ->> 'change')::integer, 100,
  '1 to 14 Nov against the 14 days before gives the change in percent');
select is(pg_temp.november() -> 'totals' -> 'finishedPercent', 'null'::jsonb,
  'read to the end has no percentage from 3 readers');
select is((pg_temp.november() -> 'totals' -> 'likes' ->> 'now')::integer, 6,
  'likes by other people are counted');
select is(jsonb_array_length(pg_temp.november() -> 'chapters'), 5, 'one row per published chapter');
select is((pg_temp.november() -> 'chapters' -> 0 ->> 'likesPer100')::numeric, 15.0,
  'premium rates are per 100 reads');
select is(pg_temp.november() -> 'readThrough' -> 'chapters' -> 4 -> 'reached', 'null'::jsonb,
  'three readers from chapter 4 to 5 show as fewer than 5');
select is(pg_temp.november() -> 'readThrough' -> 'chapters' -> 4 -> 'percent', 'null'::jsonb,
  'with no percentage');
select is(pg_temp.november() -> 'hours' -> 0,
  '{"weekday": 2, "hour": 21, "reads": 12}'::jsonb, 'reads by weekday and hour, Romanian time');
select is(pg_temp.november() -> 'sources' -> 0, '{"source": "discover", "reads": 10}'::jsonb,
  'reads by where they started');
select is(position('00000000-0000-4000-8000' in pg_temp.november()::text), 0,
  'no user ID anywhere in the stats');
select throws_ok($$ select public.story_stats('statia-meteo-seed01', '2026-11-14', '2026-11-01') $$,
  '22023', null, 'a period that ends before it starts is refused');
select throws_ok($$ select public.stats_raw_totals(array['00000000-0000-4000-9000-000000000001'::uuid],
    '00000000-0000-4000-8000-000000000001', '2026-11-01', '2026-11-14', true) $$,
  '42501', null, 'nobody calls the raw totals directly');

/* ---------- 2. Free writers with premium closed ---------- */

select pg_temp.as_postgres();
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((pg_temp.november() -> 'totals' -> 'reads' ->> 'now')::integer, 40,
  'a free writer still sees the free totals');
select ok(pg_temp.november() -> 'totals' -> 'reads' -> 'before' = 'null'::jsonb
    and pg_temp.november() -> 'chapters' -> 0 -> 'likesPer100' = 'null'::jsonb,
  'but no period before and no rates');
select ok(pg_temp.november() -> 'readThrough' = 'null'::jsonb
    and pg_temp.november() -> 'countries' = 'null'::jsonb
    and pg_temp.november() -> 'hours' = 'null'::jsonb
    and pg_temp.november() -> 'sources' = 'null'::jsonb,
  'and no premium section, so nothing is made up');

/* ---------- 3. Everyone else (denied) ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.november() ->> 'outcome', 'not_found', 'another writer gets not_found');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(pg_temp.november() ->> 'outcome', 'not_found', 'staff get not_found too: the stats are the writer''s');
select pg_temp.as_postgres();
set local role anon;
select throws_ok($$ select public.story_stats(null, '2026-11-01', '2026-11-14') $$, '42501', null,
  'a signed-out visitor can''t call it');

/* ---------- 4. Recording a read, and who reads the new totals ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select public.record_chapter_read('statia-meteo-seed01', 'stat0002', 'search');
select public.record_chapter_read('statia-meteo-seed01', 'stat0002', 'https://example.org/page');
select pg_temp.as_postgres();
select is((select string_agg(read_source || '=' || total, ',' order by read_source)
    from public.chapter_reads_by_source join public.chapters on chapters.id = chapter_id
    where chapters.code = 'stat0002'), 'other=1,search=1',
  'a read adds to its source, and anything else counts as other');
select is((select sum(total)::integer from public.chapter_reads_by_hour
    join public.chapters on chapters.id = chapter_id where chapters.code = 'stat0002'), 2,
  'and to the hour''s total');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.chapter_reads_by_hour)
    + (select count(*)::integer from public.chapter_reads_by_source), 0,
  'denied: chapter_reads_by_hour_select_staff, denied: chapter_reads_by_source_select_staff, a writer reads no raw totals, not even their own');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok((select count(*) from public.chapter_reads_by_hour) > 0,
  'allowed: chapter_reads_by_hour_select_staff, staff who may view stories read the hourly totals');
select ok((select count(*) from public.chapter_reads_by_source) > 0,
  'allowed: chapter_reads_by_source_select_staff, and where reads came from');

select pg_temp.as_postgres();
select * from finish();
rollback;
