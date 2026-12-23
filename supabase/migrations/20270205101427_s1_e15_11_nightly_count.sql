-- S1-E15-11 (bug): the nightly count, count-daily-metrics, finishes every night.
--
-- Two counts asked chapter_is_readable() about every chapter in the database, the library of classics
-- included, so their time grew with the library. Each now narrows to the chapters that can change its
-- number first; the numbers themselves are the same. The night job also gets a longer time limit, and
-- the days it missed are counted again here.
-- Called by: pg_cron (run_daily_metrics) and compute_daily_metrics(). Writes: public.daily_metrics.

/**
 * How many writers have a readable chapter published by a day, in total ('all') and by market.
 * Inputs: the day. Returns: one row per market. Part of compute_daily_metrics() (S1-E15-02).
 */
create or replace function public.writers_published_by_market(for_day date)
returns table (market text, writer_count integer)
language sql stable security definer set search_path = ''
as $$
  -- Members' chapters only, picked before the per-chapter check: "materialized" keeps the database
  -- from running that check on library chapters first.
  with member_chapters as materialized (
    select chapters.id, stories.user_id
    from public.stories
    join public.chapters on chapters.story_id = stories.id
    where stories.classic_author_id is null
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and (chapters.first_published_at at time zone 'Europe/Bucharest')::date <= for_day
  ),
  writers as (
    select distinct member_chapters.user_id,
      case when markets.is_open then profiles.country_code else 'other' end as market
    from member_chapters
    join public.profiles on profiles.id = member_chapters.user_id
    left join public.markets on markets.country_code = profiles.country_code
    where public.chapter_is_readable(member_chapters.id)
      and public.counts_for_metrics(member_chapters.user_id)
  )
  select 'all', count(distinct user_id)::integer from writers
  union all
  select coalesce(writers.market, 'other'), count(*)::integer from writers
  group by coalesce(writers.market, 'other');
$$;

/**
 * The share of a chapter's readers who read the next one in its first week, for next chapters
 * released 36 to 6 days before the day. Returns a percentage, or null with nothing to divide by.
 * Part of compute_daily_metrics() (S1-E15-02).
 */
create or replace function public.return_rate_on(for_day date)
returns numeric
language sql stable security definer set search_path = ''
as $$
  -- Only a story that somebody has read, with a chapter released in the window, can add to either
  -- side of the division.
  with stories_in_play as materialized (
    select distinct chapters.story_id
    from public.chapter_reads
    join public.chapters on chapters.id = chapter_reads.chapter_id
    where exists (
      select 1 from public.chapters as releases
      where releases.story_id = chapters.story_id
        and releases.status = 'published'
        and releases.deleted_at is null
        and (releases.first_published_at at time zone 'Europe/Bucharest')::date
              between for_day - 36 and for_day - 6)
  ),
  candidates as materialized (
    select chapters.id, chapters.story_id, chapters.position,
      (chapters.first_published_at at time zone 'Europe/Bucharest')::date as released_on
    from stories_in_play
    join public.chapters on chapters.story_id = stories_in_play.story_id
    where chapters.status = 'published' and chapters.deleted_at is null
  ),
  readable as (
    select * from candidates where public.chapter_is_readable(candidates.id)
  ),
  pairs as (
    select readable.id as previous_id,
      lead(readable.id) over (partition by readable.story_id order by readable.position) as next_id,
      lead(readable.released_on) over (partition by readable.story_id order by readable.position) as next_released_on
    from readable
  ),
  counted as (
    select
      (select coalesce(sum(reads.total), 0) from public.chapter_reads as reads
        where reads.chapter_id = pairs.next_id
          and reads.read_on between pairs.next_released_on and pairs.next_released_on + 6) as next_reads,
      (select coalesce(sum(reads.total), 0) from public.chapter_reads as reads
        where reads.chapter_id = pairs.previous_id and reads.read_on < pairs.next_released_on) as previous_reads
    from pairs
    where pairs.next_id is not null
      and pairs.next_released_on between for_day - 36 and for_day - 6
  )
  select case when sum(previous_reads) > 0
    then round(100.0 * sum(next_reads) / sum(previous_reads), 1) end
  from counted;
$$;

/**
 * Counts again each of the last 30 days that has no numbers, from the first day ever counted.
 * Returns how many days it counted. Raises what compute_daily_metrics() raises.
 * Weekly and monthly active members and retention can only be counted on the night itself, so a
 * day counted here has none of those. Called once by this migration; safe to call again.
 */
create or replace function public.count_missing_daily_metrics()
returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  yesterday date := (now() at time zone 'Europe/Bucharest')::date - 1;
  first_counted date := (select min(metric_date) from public.daily_metrics);
  missing_day date;
  days_counted integer := 0;
begin
  -- Nothing was ever counted (a new database): there is nothing to fill.
  if first_counted is null then
    return 0;
  end if;

  -- Every night writes a chapter_reads row, so a day without one is a day the job did not finish.
  for missing_day in
    select day::date
    from generate_series(greatest(first_counted, yesterday - 29), yesterday, interval '1 day') as day
    where not exists (select 1 from public.daily_metrics
                      where metric_date = day::date and metric = 'chapter_reads')
  loop
    perform public.compute_daily_metrics(missing_day);
    days_counted := days_counted + 1;
  end loop;

  return days_counted;
end;
$$;

-- Server only, like the other counting functions.
revoke all on function public.count_missing_daily_metrics() from public, anon, authenticated;

-- The same time (04:07 UTC) and name, so this replaces the job. The time limit is set as its own
-- statement: a limit set inside a function doesn't apply to the statement already running.
select cron.schedule('count-daily-metrics', '7 4 * * *',
  $job$set statement_timeout = '15min'; select public.run_daily_metrics();$job$);

set statement_timeout = '15min';
select public.count_missing_daily_metrics();
reset statement_timeout;
