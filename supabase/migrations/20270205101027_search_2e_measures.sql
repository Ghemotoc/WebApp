-- SEARCH-2e: search measures (doc "Search: smart search with typo fixes and meaning", tab Stories;
-- approved as recommended by Robert on 10 Dec 2026, 10:16 UTC).
--
-- Robert wants to see how often search fails, so he knows whether the smart search work helped.
-- The page counts each finished search in one of three sizes (nothing found, 1 to 5, 6 or more)
-- and whether a corrected spelling or filters read from plain words were used; the owner and
-- admins see the weekly share with no results on the staff Metrics page.
--   search_counts          one row a day and size: totals only, never the words, never who
--   count_search()         adds one search; anyone may call it, it stores three small facts
--   admin_search_measures() the last weeks for the Metrics page, owner and admins only
--   purge_old_search_counts() pg_cron, daily: rows older than daily_metrics_keep_years (3)
-- No personal data: no user, no words, no address (CLAUDE.md rules 7 and 12). The browser event
-- search_performed (docs/analytics-events.md) carries the same facts once analytics is on.
-- Tests: 496-search-measures.test.sql.

/* ---------- 1. The counts ---------- */

create table public.search_counts (
  counted_on date not null,
  -- Three sizes only, so no count can single out a search.
  result_size text not null,
  searches integer not null default 0,
  -- How many of them showed a corrected spelling (SEARCH-2a).
  with_correction integer not null default 0,
  -- How many of them read filters from plain words (SEARCH-2c).
  with_filters integer not null default 0,
  constraint search_counts_pkey primary key (counted_on, result_size),
  constraint search_counts_size_known check (result_size in ('none', 'few', 'many')),
  constraint search_counts_not_negative check (
    searches >= 0 and with_correction >= 0 and with_filters >= 0)
);

comment on table public.search_counts is
  'kind: platform. How many searches each day found nothing, 1 to 5 or 6 or more stories, and how many used a corrected spelling or filters read from words: totals only, never the words or who searched (SEARCH-2e).';

alter table public.search_counts enable row level security;

-- Who: the owner and admins in a staff session (may_see_march_numbers()). Why: the search
-- measures sit beside the March numbers on the Metrics page; they are totals only, but nobody
-- else needs them. Writes go only through count_search() and purge_old_search_counts().
create policy search_counts_select_march_numbers on public.search_counts
  for select to authenticated
  using ((select public.may_see_march_numbers()));

grant select on public.search_counts to authenticated;

/* ---------- 2. Counting a search ---------- */

/**
 * count_search: adds one finished search to today's totals (Romanian day).
 * Inputs: result_size ('none', 'few' for 1 to 5, 'many' for 6 or more), used_correction (the page
 * showed corrected words), used_filters (filters were read from the words).
 * Returns: nothing. Errors: 22023 for an unknown size.
 * Where it fits: the Search page calls it once per search, after the stories load
 * (useSearchMeasure()). Anyone may call it: it stores no personal data, and a wrong count harms
 * only a total staff read as a trend.
 */
create or replace function public.count_search(
  result_size text, used_correction boolean, used_filters boolean
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  -- Step 1: three sizes only.
  if result_size is null or result_size not in ('none', 'few', 'many') then
    raise exception 'Unknown result size.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: add one to today's row, Romanian time like the other daily totals.
  insert into public.search_counts as counts
    (counted_on, result_size, searches, with_correction, with_filters)
  values (
    (now() at time zone 'Europe/Bucharest')::date, count_search.result_size, 1,
    case when coalesce(used_correction, false) then 1 else 0 end,
    case when coalesce(used_filters, false) then 1 else 0 end)
  -- The constraint is named because the parameter shares the column's name, and a column list
  -- here would be ambiguous between the two (error 42702).
  on conflict on constraint search_counts_pkey do update
    set searches = counts.searches + 1,
        with_correction = counts.with_correction + excluded.with_correction,
        with_filters = counts.with_filters + excluded.with_filters;
end;
$$;

comment on function public.count_search(text, boolean, boolean) is
  'Adds one finished search to today''s totals by result size; never the words or who (SEARCH-2e).';

revoke all on function public.count_search(text, boolean, boolean) from public;
grant execute on function public.count_search(text, boolean, boolean) to anon, authenticated;

/* ---------- 3. Reading the measures ---------- */

/**
 * admin_search_measures: the last weeks of search totals for the staff Metrics page.
 * Inputs: week_count (how many weeks, 1 to 26, newest first; 8 when not given).
 * Returns: [{ "week_start": "2026-12-07", "searches", "found_nothing", "with_correction",
 * "with_filters" }, …], only weeks that have searches. Errors: 42501 (hint not_allowed) for
 * anyone but the owner and admins in a staff session.
 * Where it fits: useSearchMeasures() on the Metrics page, under the March numbers.
 */
create or replace function public.admin_search_measures(week_count integer default 8)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  weeks integer := least(greatest(coalesce(week_count, 8), 1), 26);
  first_week date;
begin
  -- Step 1: owner and admins only, like the March numbers.
  if not public.may_see_march_numbers() then
    raise exception 'Only the owner and admins can see these numbers.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: weeks start on Monday, the Romanian calendar's first day.
  first_week := date_trunc('week', (now() at time zone 'Europe/Bucharest')::date)::date
    - (weeks - 1) * 7;
  return coalesce((
    select jsonb_agg(week_totals order by week_totals.week_start desc)
    from (
      select date_trunc('week', counts.counted_on)::date as week_start,
             sum(counts.searches)::integer as searches,
             sum(counts.searches) filter (where counts.result_size = 'none')::integer
               as found_nothing,
             sum(counts.with_correction)::integer as with_correction,
             sum(counts.with_filters)::integer as with_filters
      from public.search_counts as counts
      where counts.counted_on >= first_week
      group by 1
    ) as week_totals
  ), '[]'::jsonb);
end;
$$;

comment on function public.admin_search_measures(integer) is
  'The staff Metrics page: searches a week, how many found nothing and how many used a correction or read filters; owner and admins only (SEARCH-2e).';

revoke all on function public.admin_search_measures(integer) from public, anon;
grant execute on function public.admin_search_measures(integer) to authenticated;

/* ---------- 4. Keeping them only as long as the other totals ---------- */

/**
 * purge_old_search_counts: deletes search totals older than daily_metrics_keep_years (3), the
 * same as the March numbers (docs/retention.md).
 * Returns: how many rows went. Internal: pg_cron, daily at 04:11.
 */
create or replace function public.purge_old_search_counts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  keep_years integer := coalesce(
    public.setting_value('daily_metrics_keep_years') #>> '{}', '3')::integer;
  removed integer;
begin
  delete from public.search_counts
  where counted_on < (now() at time zone 'Europe/Bucharest')::date - make_interval(years => keep_years);
  get diagnostics removed = row_count;
  return removed;
end;
$$;

comment on function public.purge_old_search_counts() is
  'Internal: deletes search totals older than daily_metrics_keep_years (SEARCH-2e).';

revoke all on function public.purge_old_search_counts() from public;

select cron.schedule('purge-old-search-counts', '11 4 * * *',
  $$select public.purge_old_search_counts()$$);
