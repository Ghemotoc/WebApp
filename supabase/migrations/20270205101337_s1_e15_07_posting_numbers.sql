/**
 * S1-E15-07 (GROWTH-STATS-2): how regularly members post, on Staff › Metrics.
 *
 * Why: the goal is 1,000 regular posters, a member who published in 3 of the last 4 weeks
 * (Robert, 22 Dec 2026). Four more numbers say why that one moves: who posted this week, who
 * publishes soon after joining, who publishes a second piece and whether a first piece gets a
 * comment within a day.
 *
 * What it does:
 * 1. member_pieces(): the published chapters that count, in each member's own order. A piece is a
 *    chapter, poem or essay in a work anyone can open (counted_member_works(), GROWTH-STATS-1). Its
 *    day is the first time it was published, so an edit never counts.
 * 2. posting_totals(): the eight counts behind the five numbers, for any day.
 * 3. The nightly job stores them in daily_metrics; the last 12 weeks are counted once, here.
 * 4. admin_posting_numbers(): what the page reads, for the owner and admins only.
 * Totals only: no user ID, no name, nothing about one person, and no new data is collected.
 * Who calls it: src/features/staff/api/postingNumbers.ts; the pg_cron job count-daily-metrics.
 * Test: supabase/tests/database/603-posting-numbers.test.sql.
 */

/* ---------- 1. The pieces that count ---------- */

/**
 * member_pieces: every published chapter in a work that counts, with its place among its writer's.
 * Inputs: none. Returns: one row per chapter; place 1 is the member's first piece. Raises: nothing.
 * Internal: it returns IDs, so only other functions call it.
 */
create function public.member_pieces()
returns table (chapter_id uuid, story_id uuid, member_id uuid, published_at timestamptz,
  published_on date, place bigint)
language sql stable security definer set search_path = ''
as $$
  select chapters.id, chapters.story_id, stories.user_id, chapters.first_published_at,
    (chapters.first_published_at at time zone 'Europe/Bucharest')::date,
    row_number() over (partition by stories.user_id
                       order by chapters.first_published_at, chapters.position, chapters.id)
  from public.counted_member_works() as works
  join public.stories on stories.id = works.story_id
  join public.chapters on chapters.story_id = works.story_id
  where chapters.status = 'published'
    and chapters.deleted_at is null
    and chapters.first_published_at is not null
    and not public.is_moderated_away('chapter', chapters.id);
$$;
comment on function public.member_pieces() is
  'Internal: members'' published chapters anyone can open, in each member''s own order (S1-E15-07).';
revoke execute on function public.member_pieces() from public, anon, authenticated;

/**
 * first_outside_comment_at: when another member first commented on a chapter.
 * Inputs: target_chapter; writer_id, whose own comments don't count.
 * Returns: the time, or null when nobody has. A deleted or removed comment doesn't count, nor one
 *   by an account that doesn't count as a member (counts_for_metrics()). Raises: nothing.
 * Internal: posting_totals() and the list of first pieces (S1-E15-08).
 */
create function public.first_outside_comment_at(target_chapter uuid, writer_id uuid)
returns timestamptz
language sql stable security definer set search_path = ''
as $$
  select min(comments.created_at) from public.comments
  where comments.chapter_id = target_chapter
    and comments.user_id <> writer_id
    and comments.deleted_at is null
    and not public.is_moderated_away('comment', comments.id)
    and public.counts_for_metrics(comments.user_id);
$$;
comment on function public.first_outside_comment_at(uuid, uuid) is
  'Internal: when another member first commented on a chapter, or null (S1-E15-07).';
revoke execute on function public.first_outside_comment_at(uuid, uuid) from public, anon, authenticated;

/* ---------- 2. The counts ---------- */

/**
 * posting_totals: the eight counts behind the five posting numbers, as they stood at a day's end.
 * Input: for_day, a Romanian date. Raises: nothing.
 * Returns: one row per count. "Ago" is counted from the morning after for_day, when the job runs:
 *   - regular_posters: members who published in at least 3 of the 4 seven-day blocks ending that day;
 *   - weekly_posters: members who published in the last 7 days;
 *   - newcomers and newcomers_published: members who joined 15 to 42 days ago, and those of them
 *     who published within 14 days of joining;
 *   - first_pieces and second_pieces: first pieces out 15 to 42 days ago, and how many of those
 *     writers published another within 14 days;
 *   - first_pieces_due and first_pieces_answered: first pieces out 2 to 29 days ago, and those
 *     another member commented on within 24 hours.
 *   Everyone counted has had the whole time to do it, so a share never dips for the newest.
 * Internal: compute_posting_metrics().
 */
create function public.posting_totals(for_day date)
returns table (metric text, value bigint)
language sql stable security definer set search_path = ''
as $$
  -- Step 1: the pieces and the members, read once.
  with pieces as materialized (select * from public.member_pieces() where published_on <= for_day),
  members as materialized (select * from public.counted_members()),
  -- Step 2: in how many of the last four seven-day blocks each member published.
  recent as (
    select member_id, count(distinct (for_day - published_on) / 7) as weeks_with_a_piece,
      bool_or(published_on > for_day - 7) as posted_this_week
    from pieces where published_on > for_day - 28 group by member_id
  ),
  -- Step 3: the members old enough to have had their 14 days, and whether they published in them.
  newcomers as (
    select exists (select 1 from pieces where pieces.member_id = members.member_id
                     and pieces.published_on <= members.joined_on + 14) as has_published
    from members where members.joined_on between for_day - 41 and for_day - 14
  ),
  -- Step 4: first pieces with 14 days behind them, and whether a second followed in time.
  first_pieces as (
    select exists (select 1 from pieces as later where later.member_id = pieces.member_id
                     and later.place > 1 and later.published_on <= pieces.published_on + 14) as has_second
    from pieces where place = 1 and published_on between for_day - 41 and for_day - 14
  ),
  -- Step 5: first pieces with a full day behind them, and whether a comment came within it.
  due as (
    select public.first_outside_comment_at(chapter_id, member_id)
             <= published_at + interval '24 hours' as was_answered
    from pieces where place = 1 and published_on between for_day - 28 and for_day - 1
  )
  -- Step 6: the counts.
  select 'regular_posters', count(*) from recent where weeks_with_a_piece >= 3
  union all select 'weekly_posters', count(*) from recent where posted_this_week
  union all select 'newcomers', count(*) from newcomers
  union all select 'newcomers_published', count(*) from newcomers where has_published
  union all select 'first_pieces', count(*) from first_pieces
  union all select 'second_pieces', count(*) from first_pieces where has_second
  union all select 'first_pieces_due', count(*) from due
  union all select 'first_pieces_answered', count(*) from due where was_answered;
$$;
comment on function public.posting_totals(date) is
  'Internal: the counts behind the posting numbers at the end of a day, totals only (S1-E15-07).';
revoke execute on function public.posting_totals(date) from public, anon, authenticated;

/* ---------- 3. Every night ---------- */

alter table public.daily_metrics drop constraint daily_metrics_known_metric;
alter table public.daily_metrics add constraint daily_metrics_known_metric check (metric in (
  'writers_published', 'signed_up_readers', 'chapter_reads', 'return_rate',
  'active_members', 'weekly_active_members', 'monthly_active_members', 'sign_ups', 'stories_read',
  'chapters_finished', 'minutes_in_app', 'minutes_reading', 'writers_publishing',
  'retention_day_1', 'retention_day_7', 'retention_day_30',
  'regular_posters', 'weekly_posters', 'newcomers', 'newcomers_published',
  'first_pieces', 'second_pieces', 'first_pieces_due', 'first_pieces_answered'));

/**
 * compute_posting_metrics: stores a day's posting counts.
 * Input: for_day, a Romanian date. Returns how many rows it stored; a second run replaces them.
 * Raises: nothing. Internal: compute_daily_metrics(), and once below for the weeks already past.
 */
create function public.compute_posting_metrics(for_day date) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  stored integer;
begin
  insert into public.daily_metrics (metric_date, metric, value)
  select for_day, totals.metric, totals.value from public.posting_totals(for_day) as totals
  on conflict (metric_date, metric, market) do update set value = excluded.value;
  get diagnostics stored = row_count;
  return stored;
end;
$$;
comment on function public.compute_posting_metrics(date) is
  'Internal: stores one day''s posting counts (S1-E15-07).';
revoke execute on function public.compute_posting_metrics(date) from public, anon, authenticated;

/**
 * compute_daily_metrics: as in S1-E15-02 and S1-E15-04, now with the posting counts (S1-E15-07).
 * Input: for_day, or null for yesterday. Returns how many rows the day holds.
 */
create or replace function public.compute_daily_metrics(for_day date default null) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  counted_day date := coalesce(for_day, (now() at time zone 'Europe/Bucharest')::date - 1);
  keep_years integer := coalesce(public.setting_value('daily_metrics_keep_years'), '3')::text::integer;
  return_rate numeric := public.return_rate_on(counted_day);
  stored integer;
begin
  -- Step 1: forget the day's earlier numbers, except those that only the night itself can count.
  delete from public.daily_metrics where metric_date = counted_day
    and metric not in ('weekly_active_members', 'monthly_active_members',
                       'retention_day_1', 'retention_day_7', 'retention_day_30');

  -- Step 2: writers who published, in total and by market.
  insert into public.daily_metrics (metric_date, metric, market, value)
  select counted_day, 'writers_published', writers.market, writers.writer_count
  from public.writers_published_by_market(counted_day) as writers;

  -- Step 3: signed-up readers and the day's chapter reads.
  insert into public.daily_metrics (metric_date, metric, value) values
    (counted_day, 'signed_up_readers', public.signed_up_reader_count(counted_day)),
    (counted_day, 'chapter_reads', (select coalesce(sum(total), 0) from public.chapter_reads
                                    where read_on = counted_day));

  -- Step 4: the return rate, only when there is something to divide by.
  if return_rate is not null then
    insert into public.daily_metrics (metric_date, metric, value)
    values (counted_day, 'return_rate', return_rate);
  end if;

  -- Step 5 (S1-E15-04): the investor numbers.
  perform public.compute_investor_metrics(counted_day);

  -- Step 6 (S1-E15-07): how regularly members post.
  perform public.compute_posting_metrics(counted_day);

  -- Step 7: aggregated numbers are kept three years (decided 17 Oct 2026, 12:34).
  delete from public.daily_metrics
  where metric_date < (now() at time zone 'Europe/Bucharest')::date - make_interval(years => keep_years);

  select count(*)::integer into stored from public.daily_metrics where metric_date = counted_day;
  return stored;
end;
$$;
comment on function public.compute_daily_metrics(date) is
  'Counts one day''s March test, investor and posting numbers and deletes those older than 3 years (S1-E15-02, S1-E15-04, S1-E15-07).';

-- The last 12 Sundays and yesterday, counted once, so the graphs open with a line. Only from the
-- day the first member joined; what was deleted since then is no longer counted.
select public.compute_posting_metrics(days.on_day)
from (
  select (date_trunc('week', today.day::timestamp)::date - 1) - 7 * weeks_back as on_day
  from (select (now() at time zone 'Europe/Bucharest')::date as day) as today,
    generate_series(0, 11) as weeks_back
  union
  select (now() at time zone 'Europe/Bucharest')::date - 1
) as days
where days.on_day >= (select min(members.joined_on) from public.counted_members() as members);

/* ---------- 4. What the page reads ---------- */

/**
 * admin_posting_numbers: the posting numbers on Staff › Metrics, week by week.
 * Input: weeks, how many weeks back at most (1 to 104).
 * Returns: a JSON list, oldest first, one item per week that has a counted night:
 *   {starts_on (a Monday), counted_on (its last counted night), and the eight counts of
 *   posting_totals()}. The newest item is the latest night.
 * Raises: 42501 for anyone but the owner and admins in a staff session.
 */
create function public.admin_posting_numbers(weeks integer default 26)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  this_week date := date_trunc('week', now() at time zone 'Europe/Bucharest')::date;
  first_week date := this_week - 7 * (least(greatest(coalesce(weeks, 26), 1), 104) - 1);
begin
  -- Step 1: owner and admins only (architecture 1.8.3), as the page's other numbers.
  if not public.may_see_march_numbers() then
    raise exception 'Only the owner and admins can see the posting numbers.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: each week's last counted night, then that night's counts as one object.
  return (
    with nights as (
      select date_trunc('week', metric_date::timestamp)::date as starts_on, max(metric_date) as counted_on
      from public.daily_metrics
      where metric = 'regular_posters' and metric_date >= first_week
      group by 1
    ),
    listed as (
      select nights.starts_on, nights.counted_on, jsonb_object_agg(daily_metrics.metric, daily_metrics.value) as counts
      from nights
      join public.daily_metrics on daily_metrics.metric_date = nights.counted_on
        and daily_metrics.metric in ('regular_posters', 'weekly_posters', 'newcomers', 'newcomers_published',
          'first_pieces', 'second_pieces', 'first_pieces_due', 'first_pieces_answered')
      group by nights.starts_on, nights.counted_on
    )
    select coalesce(jsonb_agg(
      jsonb_build_object('starts_on', starts_on, 'counted_on', counted_on) || counts order by starts_on), '[]'::jsonb)
    from listed);
end;
$$;
comment on function public.admin_posting_numbers(integer) is
  'The staff Metrics page''s posting numbers week by week, totals only, for the owner and admins (S1-E15-07).';
revoke execute on function public.admin_posting_numbers(integer) from public, anon;
grant execute on function public.admin_posting_numbers(integer) to authenticated;
