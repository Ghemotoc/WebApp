-- PREMIUM-4, part 1: two more read totals for Story stats (Robert, 30 Nov 2026; board D22).
--
-- What it adds:
-- - chapter_reads_by_hour: how many times each chapter was read in each hour of each day,
--   Romanian time, for "Best time to publish" (weekday by hour);
-- - chapter_reads_by_source: how many reads started from each kind of place (Read and Home,
--   search, tags, a writer's profile, a shared link, other), for "Where reads come from".
-- Both are totals only, like chapter_reads (Q7): never who read, never a web address or a
-- referrer (the privacy check in the PREMIUM-4 spec: the browser sends one of six words, not the
-- page it came from). record_chapter_read() now adds to both, and takes the read's source.
-- Who calls it: src/features/reading/api/chapter.ts (record_chapter_read). What reads the
-- totals: story_stats() in …_premium4_02_story_stats.sql, for the writer of the story only.

create table public.chapter_reads_by_hour (
  chapter_id uuid not null references public.chapters (id) on delete cascade,
  read_on date not null,
  read_hour smallint not null,
  total integer not null default 0,
  primary key (chapter_id, read_on, read_hour),
  constraint chapter_reads_by_hour_hour_of_day check (read_hour between 0 and 23),
  constraint chapter_reads_by_hour_total_not_negative check (total >= 0)
);

comment on table public.chapter_reads_by_hour is
  'kind: platform. How many times each chapter was read in each hour of each day, Romanian time: totals only, never who read (PREMIUM-4, Best time to publish).';

alter table public.chapter_reads_by_hour enable row level security;

-- Who: staff who may view stories. Why: to check a story's numbers from the admin site, as with
-- the country totals. Writers read their own through story_stats(); readers never read it.
-- Writes go only through record_chapter_read().
create policy chapter_reads_by_hour_select_staff on public.chapter_reads_by_hour
  for select to authenticated
  using ((select public.staff_may('stories', 'view')));

grant select on public.chapter_reads_by_hour to authenticated;

create table public.chapter_reads_by_source (
  chapter_id uuid not null references public.chapters (id) on delete cascade,
  read_on date not null,
  read_source text not null,
  total integer not null default 0,
  primary key (chapter_id, read_on, read_source),
  -- Six words only, so no address or other detail can ever be stored here.
  constraint chapter_reads_by_source_known check (
    read_source in ('discover', 'search', 'tags', 'profile', 'shared_link', 'other')),
  constraint chapter_reads_by_source_total_not_negative check (total >= 0)
);

comment on table public.chapter_reads_by_source is
  'kind: platform. How many reads of each chapter each day started from each kind of place (Read and Home, search, tags, a profile, a shared link, other): totals only, never who read or a web address (PREMIUM-4).';

alter table public.chapter_reads_by_source enable row level security;

-- Who: staff who may view stories. Why: as for the hourly totals. Writers read their own through
-- story_stats(); readers never read it. Writes go only through record_chapter_read().
create policy chapter_reads_by_source_select_staff on public.chapter_reads_by_source
  for select to authenticated
  using ((select public.staff_may('stories', 'view')));

grant select on public.chapter_reads_by_source to authenticated;

-- The old two-argument function goes, so the new one with its optional source is the only one
-- (two functions with the same first two arguments would leave the API unsure which to call).
drop function public.record_chapter_read(text, text);

/*
 * record_chapter_read(): adds one to a chapter's read totals when a signed-in reader opens it
 * (S1-E4-01a): today's total, the reader's country's (MARKETS-2d), and now the hour's and the
 * source's (PREMIUM-4). The writer's own reads are left out. Nothing about the reader is kept.
 *
 * @param story_slug - the story's address
 * @param chapter_code - the chapter's code
 * @param read_source - where the read started: discover, search, tags, profile, shared_link or
 *   other; anything else (or nothing, from an older tab) counts as other
 * @returns true when it was counted
 * @raises insufficient_privilege when signed out (a teaser isn't a read)
 */
create function public.record_chapter_read(story_slug text, chapter_code text, read_source text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  story public.stories;
  read_chapter_id uuid;
  -- The Romanian moment of the read: its day and its hour (Q7).
  romanian_now timestamp := now() at time zone 'Europe/Bucharest';
  known_source text;
begin
  if caller_id is null then
    raise exception 'Sign in to read chapters.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the same rules as get_chapter(); the writer's own reads are left out.
  select * into story from public.reader_visible_story(story_slug);
  if not found or story.user_id = caller_id then
    return false;
  end if;
  select chapters.id into read_chapter_id from public.chapters
  where chapters.code = chapter_code and chapters.story_id = story.id
    and public.chapter_is_readable(chapters.id);
  if read_chapter_id is null then
    return false;
  end if;
  -- Step 2: one more on today's total; nothing about the reader is kept.
  insert into public.chapter_reads (chapter_id, read_on, total)
  values (read_chapter_id, romanian_now::date, 1)
  on conflict (chapter_id, read_on) do update set total = public.chapter_reads.total + 1;
  -- Step 3 (MARKETS-2d): the same one on the day's total for the reader's country (the country on
  -- their profile), for "Popular in". Still a total only: no reader is kept.
  insert into public.chapter_reads_by_country (chapter_id, read_on, country_code, total)
  select read_chapter_id, romanian_now::date, profiles.country_code, 1
  from public.profiles
  where profiles.id = caller_id and profiles.country_code is not null
  on conflict (chapter_id, read_on, country_code)
    do update set total = public.chapter_reads_by_country.total + 1;
  -- Step 4 (PREMIUM-4): the hour's total, for Best time to publish.
  insert into public.chapter_reads_by_hour (chapter_id, read_on, read_hour, total)
  values (read_chapter_id, romanian_now::date, extract(hour from romanian_now)::smallint, 1)
  on conflict (chapter_id, read_on, read_hour)
    do update set total = public.chapter_reads_by_hour.total + 1;
  -- Step 5 (PREMIUM-4): the source's total, one of six words, for Where reads come from.
  known_source := case
    when read_source in ('discover', 'search', 'tags', 'profile', 'shared_link') then read_source
    else 'other' end;
  insert into public.chapter_reads_by_source (chapter_id, read_on, read_source, total)
  values (read_chapter_id, romanian_now::date, known_source, 1)
  -- By the key's name: read_source is also this function's parameter.
  on conflict on constraint chapter_reads_by_source_pkey
    do update set total = public.chapter_reads_by_source.total + 1;
  return true;
end;
$$;

comment on function public.record_chapter_read(text, text, text) is
  'Adds one to a chapter''s read totals (the day, the reader''s country, the hour and where the read started) for a chapter the caller may read; never records who (S1-E4-01a, MARKETS-2d, PREMIUM-4).';

revoke execute on function public.record_chapter_read(text, text, text) from public, anon;
grant execute on function public.record_chapter_read(text, text, text) to authenticated;
