-- Database test: the classics bulk load may switch off the writer-rank refresh for its own
-- transaction (S1-E11-16; migration s1_e11_16_classics_load_skips_rank_refresh, 4 Dec 2026).
-- Covers: with classics.skip_writer_rank on, a published chapter added by the database owner
-- leaves the writer's saved chapter count as it was (skipped); refresh_writer_rank() then brings it
-- up to date (the loader's once-per-part refresh); with the switch off again, the next chapter
-- updates the count straight away, as for every member (S1-E8-09).
-- Persona: adult_writer (…01) and the seed story (…9000…01). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

-- adult_writer's saved chapter count, read past the policies; 0 when there is no rank row.
create function pg_temp.saved_chapter_count() returns integer language sql security definer as $$
  select coalesce((select chapter_count from public.writer_ranks
                   where user_id = '00000000-0000-4000-8000-000000000001'), 0);
$$;

-- Adds one published chapter after the seed story's last one; code_end tells the codes apart.
create function pg_temp.publish_chapter(code_end text) returns void language sql as $$
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  select '00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
    'skr471' || code_end, coalesce(max(position), 0) + 1, 'Capitol', 'x', 300,
    'published', 'Capitol', 'Text.', 300, now()
  from public.chapters where story_id = '00000000-0000-4000-9000-000000000001';
$$;

-- Bring the rank up to date first, so the counts below start from what is really published.
select public.refresh_writer_rank('00000000-0000-4000-8000-000000000001');
create temporary table counts as select pg_temp.saved_chapter_count() as before_load;

-- 1. The switch on (the loader's set local): the chapter goes in, the rank is not worked out.
select set_config('classics.skip_writer_rank', 'on', true);
select pg_temp.publish_chapter('a1');
select is(pg_temp.saved_chapter_count(), (select before_load from counts),
  'with the classics load switch on, adding a chapter skips the writer-rank refresh');

-- 2. The loader's refresh at the end of the part counts the chapter.
select public.refresh_writer_rank('00000000-0000-4000-8000-000000000001');
select is(pg_temp.saved_chapter_count(), (select before_load + 1 from counts),
  'the loader''s one refresh at the end of the part counts every chapter it added');

-- 3. The switch off: the rank is worked out with every chapter again.
select set_config('classics.skip_writer_rank', 'off', true);
select pg_temp.publish_chapter('a2');
select is(pg_temp.saved_chapter_count(), (select before_load + 2 from counts),
  'with the switch off, a new chapter updates the writer''s rank straight away');

select * from finish();
rollback;
