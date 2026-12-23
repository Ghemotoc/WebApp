-- Migration: growth graphs on Staff › Metrics (bundle GROWTH-STATS-1; Robert, 22 Dec 2026,
-- 20:59 UTC: "in staff, I would like a graph showing how the user acquisition increased over time
-- and works increased over time and all these analytics were better").
--
-- What it does:
-- 1. counts_for_metrics() now holds the whole rule of who counts as a member, so every number says
--    the same: besides staff, the classics account and deleted accounts (S1-E15-04), it leaves out
--    unconfirmed emails, banned accounts, accounts on the staff domain and the test accounts made
--    by supabase/seed.sql and the demo top-ups (they carry "seed_persona" in their app metadata,
--    which only the service role can write).
-- 2. counted_members() and counted_member_works(): the members and the members' works that count,
--    each with its day. The staff graphs and the About page's totals (ABOUT-6) both count these
--    rows, so the two pages can't disagree.
-- 3. The writer, reader and age-group counts of the same page use the same rule from now on, and the
--    sign-ups and signed-up readers stored on earlier nights are counted again by it.
-- 4. admin_growth_numbers(): what the graphs read, for the owner and admins only. Totals only: no
--    user ID, no name, nothing about one person. No new data is collected.
-- Who calls it: src/features/staff/api/growthNumbers.ts.
-- What it calls next: may_see_march_numbers(), daily_metrics (the nightly totals).

/* ---------- 1. Who counts as a member ---------- */

/**
 * counts_for_metrics: whether an account counts as a member in every number we show.
 * Input: a profile ID. Returns true for a live member with a confirmed email who isn't staff, the
 *   classics account, banned or a test account.
 * Where it fits: note_active_minute(), the nightly counts, counted_members().
 */
create or replace function public.counts_for_metrics(person_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    join auth.users on users.id = profiles.id
    where profiles.id = person_id and profiles.deleted_at is null
      and users.email_confirmed_at is not null
      and coalesce(users.raw_app_meta_data ->> 'seed_persona', 'false') <> 'true'
      and profiles.handle is distinct from (public.setting_value('classics_account_handle') #>> '{}'))
    and not exists (select 1 from public.staff_roles where staff_roles.user_id = person_id)
    and not public.is_staff_domain_account(person_id)
    and (public.active_sanction(person_id, 'ban')).id is null;
$$;
comment on function public.counts_for_metrics(uuid) is
  'Internal: whether an account counts as a member: live, confirmed, not staff, not the classics account, not banned, not a test account (S1-E15-04, GROWTH-STATS-1).';

/* ---------- 2. The rows every page counts ---------- */

/**
 * counted_members: every member who counts, with the Romanian date they joined.
 * Inputs: none. Returns: one row per member. Errors: none.
 * Internal: it returns IDs, so only other functions call it, and they hand out totals only.
 */
create function public.counted_members()
returns table (member_id uuid, joined_on date)
language sql stable security definer set search_path = ''
as $$
  select profiles.id, (profiles.created_at at time zone 'Europe/Bucharest')::date
  from public.profiles
  where public.counts_for_metrics(profiles.id);
$$;
comment on function public.counted_members() is
  'Internal: the members who count, with the day they joined; the one definition for the staff graphs and the About page (GROWTH-STATS-1).';
revoke execute on function public.counted_members() from public, anon, authenticated;

/**
 * counted_member_works: every work by a member that anyone can open, with the Romanian date it was
 * first published: public, not deleted, not a class's, not hidden by the moderation team, not a
 * classic, with a chapter still published, by a member who counts.
 * Inputs: none. Returns: one row per work. Errors: none.
 * Internal, like counted_members().
 */
create function public.counted_member_works()
returns table (story_id uuid, published_on date)
language sql stable security definer set search_path = ''
as $$
  select stories.id, (stories.first_published_at at time zone 'Europe/Bucharest')::date
  from public.stories
  join public.counted_members() as members on members.member_id = stories.user_id
  where stories.classic_author_id is null
    and stories.first_published_at is not null
    and stories.deleted_at is null
    and stories.visibility = 'public'
    and not stories.class_only
    and not public.is_moderated_away('story', stories.id)
    and exists (select 1 from public.chapters
                where chapters.story_id = stories.id and chapters.status = 'published'
                  and chapters.deleted_at is null);
$$;
comment on function public.counted_member_works() is
  'Internal: members'' works anyone can open, with the day each was first published; the one definition for the staff graphs and the About page (GROWTH-STATS-1).';
revoke execute on function public.counted_member_works() from public, anon, authenticated;

/* ---------- 3. The page's other counts, by the same rule ---------- */

/**
 * signed_up_reader_count: as in S1-E15-02, now counting the rows of counted_members().
 * Input: for_day, the Romanian date. Returns how many had joined by its end.
 */
create or replace function public.signed_up_reader_count(for_day date) returns integer
language sql stable security definer set search_path = ''
as $$
  select count(*)::integer from public.counted_members() as members
  where members.joined_on <= for_day;
$$;
comment on function public.signed_up_reader_count(date) is
  'Internal: members who count by the end of a day (S1-E15-02, GROWTH-STATS-1).';

/**
 * writers_published_by_market: as in S1-E15-02, now only writers who count as members.
 * Input: for_day. Returns the total ('all') and one row per open market, 'other' for the rest.
 */
create or replace function public.writers_published_by_market(for_day date)
returns table (market text, writer_count integer)
language sql stable security definer set search_path = ''
as $$
  with writers as (
    select distinct stories.user_id,
      case when markets.is_open then profiles.country_code else 'other' end as market
    from public.chapters
    join public.stories on stories.id = chapters.story_id
    join public.profiles on profiles.id = stories.user_id
    left join public.markets on markets.country_code = profiles.country_code
    where public.chapter_is_readable(chapters.id)
      and stories.classic_author_id is null
      and (chapters.first_published_at at time zone 'Europe/Bucharest')::date <= for_day
      and public.counts_for_metrics(stories.user_id)
  )
  select 'all', count(distinct user_id)::integer from writers
  union all
  select coalesce(writers.market, 'other'), count(*)::integer from writers
  group by coalesce(writers.market, 'other');
$$;

/**
 * sign_ups_by_age_group: as in S1-E11-04, now only members who count.
 * Inputs: none. Returns a JSON object of totals per age group.
 */
create or replace function public.sign_ups_by_age_group() returns jsonb
language sql stable security definer set search_path = ''
as $$
  with members as (
    select public.age_band_from_birth(profiles.birth_year, profiles.birth_month,
      profiles.age_check_result, (now() at time zone 'Europe/Bucharest')::date) as band
    from public.counted_members() as counted
    join public.profiles on profiles.id = counted.member_id
  )
  select jsonb_build_object(
    '13_to_15', count(*) filter (where band = '13_to_15'),
    '16_to_17', count(*) filter (where band = '16_to_17'),
    '18_plus', count(*) filter (where band = '18_plus'),
    'not_given', count(*) filter (where band in ('unknown', 'under_13')),
    'total', count(*))
  from members;
$$;

-- The two member counts stored on earlier nights, counted again by the same rule, so the page's
-- spreadsheets and month table agree with its graphs. Only these two: the night's other numbers come
-- from data that is no longer kept, so counting a whole day again would lose them.
update public.daily_metrics
set value = case daily_metrics.metric
  when 'sign_ups' then (select count(*) from public.counted_members() as members
                        where members.joined_on = daily_metrics.metric_date)
  else public.signed_up_reader_count(daily_metrics.metric_date) end
where daily_metrics.metric in ('sign_ups', 'signed_up_readers') and daily_metrics.market = 'all';

/* ---------- 4. What the graphs read ---------- */

/**
 * growth_days: how many members joined, member works came out and classics came out on each day.
 * Inputs: none. Returns: one row per measure and day with something in it.
 * Classics follow landing_classics_count(), so the last total equals the site's own number.
 * Internal: admin_growth_numbers().
 */
create function public.growth_days()
returns table (measure text, on_day date, total bigint)
language sql stable security definer set search_path = ''
as $$
  select 'members', members.joined_on, count(*)
  from public.counted_members() as members group by members.joined_on
  union all
  select 'works', works.published_on, count(*)
  from public.counted_member_works() as works group by works.published_on
  union all
  select 'classics', (stories.first_published_at at time zone 'Europe/Bucharest')::date, count(*)
  from public.stories
  where stories.classic_author_id is not null
    and stories.deleted_at is null
    and stories.visibility = 'public'
    and stories.first_published_at is not null
    and not public.is_moderated_away('story', stories.id)
  group by (stories.first_published_at at time zone 'Europe/Bucharest')::date;
$$;
comment on function public.growth_days() is
  'Internal: new members, member works and classics per day, totals only (GROWTH-STATS-1).';
revoke execute on function public.growth_days() from public, anon, authenticated;

/**
 * growth_members_by_country: how many members who count gave each country, most first.
 * Inputs: none. Returns a JSON list of {market, count}; 'other' holds members with no country.
 * Internal: admin_growth_numbers().
 */
create function public.growth_members_by_country() returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('market', market, 'count', total)
                            order by total desc, market), '[]'::jsonb)
  from (
    select coalesce(profiles.country_code, 'other') as market, count(*) as total
    from public.counted_members() as members
    join public.profiles on profiles.id = members.member_id
    group by coalesce(profiles.country_code, 'other')
  ) as countries;
$$;
comment on function public.growth_members_by_country() is
  'Internal: members who count per country, totals only (GROWTH-STATS-1).';
revoke execute on function public.growth_members_by_country() from public, anon, authenticated;

/**
 * growth_points: the graphs' points, one per day, week or month.
 * Inputs: first_day (the range's first Romanian date), step ('day', 'week' or 'month').
 * Returns a JSON list, oldest first. Each point holds the totals by its end and the new ones in it
 *   for members, works and classics; chapter reads; active members (the different people of that
 *   day, or of the 7 or 30 days before the point's last counted night); and writers who published.
 *   Reads and active members are null where the nightly job stored nothing.
 * Internal: admin_growth_numbers().
 */
create function public.growth_points(first_day date, step text) returns jsonb
language sql stable security definer set search_path = ''
as $$
  -- Step 1: the periods, from the one holding the first day to the one holding today.
  with periods as (
    select period_start::date as starts_on, (period_start + ('1 ' || step)::interval)::date as ends_before
    from generate_series(date_trunc(step, first_day::timestamp),
      date_trunc(step, (now() at time zone 'Europe/Bucharest')::date::timestamp),
      ('1 ' || step)::interval) as period_start
  ),
  -- Step 2: the new ones per day, read once for every period.
  days as materialized (select * from public.growth_days()),
  -- The days each member who counts published a chapter on, classics left out.
  writing_days as materialized (
    select distinct stories.user_id,
      (chapters.first_published_at at time zone 'Europe/Bucharest')::date as on_day
    from public.counted_members() as members
    join public.stories on stories.user_id = members.member_id and stories.classic_author_id is null
    join public.chapters on chapters.story_id = stories.id
    where chapters.status = 'published' and chapters.deleted_at is null
  ),
  counted as (
    select periods.starts_on, periods.ends_before,
      coalesce(sum(days.total) filter (where measure = 'members'), 0) as members,
      coalesce(sum(days.total) filter (where measure = 'members' and on_day >= starts_on), 0) as new_members,
      coalesce(sum(days.total) filter (where measure = 'works'), 0) as works,
      coalesce(sum(days.total) filter (where measure = 'works' and on_day >= starts_on), 0) as new_works,
      coalesce(sum(days.total) filter (where measure = 'classics'), 0) as classics,
      coalesce(sum(days.total) filter (where measure = 'classics' and on_day >= starts_on), 0) as new_classics
    from periods left join days on days.on_day < periods.ends_before
    group by periods.starts_on, periods.ends_before
  )
  -- Step 3: each period's nightly totals and writers beside them.
  select coalesce(jsonb_agg(jsonb_build_object(
    'starts_on', counted.starts_on,
    'members', counted.members, 'new_members', counted.new_members,
    'works', counted.works, 'new_works', counted.new_works,
    'classics', counted.classics, 'new_classics', counted.new_classics,
    'reads', (select sum(value) from public.daily_metrics
              where metric = 'chapter_reads' and market = 'all'
                and metric_date >= counted.starts_on and metric_date < counted.ends_before),
    'active', (select value from public.daily_metrics
               where metric = case step when 'day' then 'active_members'
                                        when 'week' then 'weekly_active_members'
                                        else 'monthly_active_members' end
                 and metric_date >= counted.starts_on and metric_date < counted.ends_before
               order by metric_date desc limit 1),
    'writers', (select count(distinct writing_days.user_id) from writing_days
                where writing_days.on_day >= counted.starts_on
                  and writing_days.on_day < counted.ends_before)
    ) order by counted.starts_on), '[]'::jsonb)
  from counted;
$$;
comment on function public.growth_points(date, text) is
  'Internal: the staff growth graphs'' points, totals only (GROWTH-STATS-1).';
revoke execute on function public.growth_points(date, text) from public, anon, authenticated;

/**
 * admin_growth_numbers: the staff Metrics page's growth graphs.
 * Input: range_days, 30, 90 or 365, or null for everything since the first member or work.
 * Returns {step, first_day, points, members_by_country}; points as growth_points() describes. One
 *   point is a day up to 31 days, a week up to about six months, a month beyond that.
 * Errors: 42501 for anyone but the owner and admins in a staff session; 22023 for another range.
 */
create function public.admin_growth_numbers(range_days integer default null)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  today date := (now() at time zone 'Europe/Bucharest')::date;
  first_day date;
  step text;
begin
  -- Step 1: owner and admins only (architecture 1.8.3), as the page's other numbers.
  if not public.may_see_march_numbers() then
    raise exception 'Only the owner and admins can see the growth numbers.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if range_days is not null and range_days not in (30, 90, 365) then
    raise exception 'Unknown time range.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: the first day: the range's, but never before the first member joined or work came out,
  -- so a young site's graph doesn't open with months of nothing.
  select least(
    (select min(joined_on) from public.counted_members()),
    (select min(published_on) from public.counted_member_works()), today) into first_day;
  if range_days is not null then
    first_day := greatest(first_day, today - (range_days - 1));
  end if;
  -- Step 3: how long one point is, so a graph never has too many to read.
  step := case when today - first_day <= 31 then 'day'
               when today - first_day <= 190 then 'week' else 'month' end;
  return jsonb_build_object(
    'step', step,
    'first_day', first_day,
    'points', public.growth_points(first_day, step),
    'members_by_country', public.growth_members_by_country());
end;
$$;
comment on function public.admin_growth_numbers(integer) is
  'The staff Metrics page''s growth graphs: members, works, classics, reads, active members and writers over time, totals only, for the owner and admins (GROWTH-STATS-1).';
revoke execute on function public.admin_growth_numbers(integer) from public, anon;
grant execute on function public.admin_growth_numbers(integer) to authenticated;
