-- Migration: "Popular in" covers every country we have members in, not only the eleven focus
-- markets (Robert, 30 Nov 2026, 13:08 UTC: "yes" to a country outside them appearing once it has
-- members; "We are launched worldwide already, but those are markets that we focus on").
--
-- What it does:
-- 1. member_country_codes(): every country at least one confirmed, not deleted member lives in,
--    by the country on their profile (the classics account doesn't count). Internal.
-- 2. popular_in_countries_with_members() now answers those countries, whatever the
--    popular_in_countries setting says (it answered only the listed ones since this morning).
-- 3. is_popular_in_country() accepts any of those countries, so browse_stories() ranks by them.
-- 4. story_country_signals() scores stories in those countries, so the hourly job ranks them.
-- 5. The popular_in_countries setting now only names the focus markets; its description says so.
-- Who calls it: the "Popular in" drop-down (src/features/discovery), browse_stories() and the
-- hourly compute_story_country_scores() job. What it calls next: nothing new.
-- Version: renumbered from 20270205100846 to 20270205100855 after PREMIUM-4 reached main first with
-- newer versions, so the staging deploy runs it in order. Every statement is safe to run twice.

/* ---------- 1. The countries members live in ---------- */

/**
 * member_country_codes: every country at least one real member lives in.
 * Inputs: none. Returns: two-letter codes in code order. Errors: none.
 * Where it fits: the one list behind "Popular in" (the drop-down, the ranking and its check).
 */
create or replace function public.member_country_codes() returns setof text
language sql stable security definer set search_path = ''
as $$
  -- A member counts once their email is confirmed and their account isn't deleted; the classics
  -- account isn't a person, so it never makes a country appear.
  select distinct profiles.country_code
  from public.profiles
  join auth.users on users.id = profiles.id
  where profiles.country_code ~ '^[A-Z]{2}$'
    and profiles.deleted_at is null
    and users.email_confirmed_at is not null
    and not public.is_classics_account(profiles.id)
  order by profiles.country_code;
$$;
comment on function public.member_country_codes() is
  'Internal: every country at least one confirmed member lives in, for "Popular in" (Robert, 30 Nov 2026; MARKETS-2d).';
revoke execute on function public.member_country_codes() from public, anon, authenticated;

/* ---------- 2. The drop-down's countries ---------- */

/**
 * popular_in_countries_with_members: the "Popular in" countries, every one with a member.
 * Inputs: none. Returns: two-letter codes in code order (the page sorts them by name). Errors: none.
 * Where it fits: read by the Discover drop-down and the Popular See all page (MARKETS-2d).
 */
create or replace function public.popular_in_countries_with_members() returns setof text
language sql stable security definer set search_path = ''
as $$
  select member_countries.code from public.member_country_codes() as member_countries (code);
$$;
comment on function public.popular_in_countries_with_members() is
  'The "Popular in" countries: every country where at least one confirmed member lives, codes only, never counts (Robert, 30 Nov 2026; MARKETS-2d).';

/* ---------- 3. The check browse_stories() makes ---------- */

/**
 * is_popular_in_country: whether a code is one of the "Popular in" countries.
 * Inputs: a two-letter country code (upper case). Returns true or false. Errors: none.
 * Where it fits: browse_stories() refuses any other country, so a made-up code can't probe.
 */
create or replace function public.is_popular_in_country(country text) returns boolean
language sql stable security definer set search_path = ''
as $$
  select country ~ '^[A-Z]{2}$'
    and exists (select 1 from public.member_country_codes() as member_countries (code)
                where member_countries.code = country);
$$;
comment on function public.is_popular_in_country(text) is
  'Internal: whether a country is one of the "Popular in" countries, those with a member (MARKETS-2d; Robert, 30 Nov 2026).';

/* ---------- 4. The ranking's countries ---------- */

/**
 * story_country_signals: each story's reads, likes, comments and read-through per country.
 * Unchanged except for its countries: every country with a member instead of the setting's list.
 */
CREATE OR REPLACE FUNCTION "public"."story_country_signals"() RETURNS TABLE("story_id" "uuid", "country_code" "text", "reads" double precision, "raw_reads" bigint, "likes" double precision, "comments" double precision, "read_through" double precision)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  with window_start as (
    select now() - make_interval(days => public.ranking_setting('ranking_window_days', 60)::integer) as since,
      public.ranking_setting('ranking_half_life_days', 7) as half_life
  ),
  -- The "Popular in" countries: every country a confirmed member lives in (Robert, 30 Nov 2026).
  countries as (
    select member_countries.code from public.member_country_codes() as member_countries (code)
  ),
  readable as materialized (
    select * from public.readable_chapters_for_ranking()
  ),
  read_points as (
    select readable.story_id, reads.country_code,
      sum(reads.total * power(0.5,
        ((now() at time zone 'Europe/Bucharest')::date - reads.read_on) / window_start.half_life)) as points,
      sum(reads.total) as raw_total
    from readable cross join window_start
    join public.chapter_reads_by_country as reads on reads.chapter_id = readable.id
    join countries on countries.code = reads.country_code
    where reads.read_on >= (window_start.since at time zone 'Europe/Bucharest')::date
    group by readable.story_id, reads.country_code
  ),
  like_points as (
    select readable.story_id, profiles.country_code, sum(power(0.5,
      extract(epoch from now() - likes.created_at) / 86400 / window_start.half_life)) as points
    from readable cross join window_start
    join public.chapter_likes as likes on likes.chapter_id = readable.id and likes.user_id <> readable.user_id
    join public.profiles on profiles.id = likes.user_id and profiles.deleted_at is null
    join countries on countries.code = profiles.country_code
    where likes.created_at >= window_start.since
    group by readable.story_id, profiles.country_code
  ),
  comment_points as (
    select readable.story_id, profiles.country_code, sum(power(0.5,
      extract(epoch from now() - comments.created_at) / 86400 / window_start.half_life)) as points
    from readable cross join window_start
    join public.comments on comments.chapter_id = readable.id and comments.user_id <> readable.user_id
      and comments.deleted_at is null
    join public.profiles on profiles.id = comments.user_id and profiles.deleted_at is null
    join countries on countries.code = profiles.country_code
    where comments.created_at >= window_start.since
    group by readable.story_id, profiles.country_code
  ),
  chapter_ends as (
    select distinct on (readable.story_id) readable.story_id,
      first_value(readable.id) over (partition by readable.story_id order by readable.chapter_position) as first_id,
      last_value(readable.id) over (partition by readable.story_id order by readable.chapter_position
        rows between unbounded preceding and unbounded following) as last_id
    from readable
  ),
  through as (
    select read_points.story_id, read_points.country_code,
      case when chapter_ends.first_id = chapter_ends.last_id then 0
           else least(1.0, coalesce(
             (select sum(total) from public.chapter_reads_by_country as last_reads, window_start
              where last_reads.chapter_id = chapter_ends.last_id
                and last_reads.country_code = read_points.country_code
                and last_reads.read_on >= (window_start.since at time zone 'Europe/Bucharest')::date)::double precision
             / nullif((select sum(total) from public.chapter_reads_by_country as first_reads, window_start
              where first_reads.chapter_id = chapter_ends.first_id
                and first_reads.country_code = read_points.country_code
                and first_reads.read_on >= (window_start.since at time zone 'Europe/Bucharest')::date), 0), 0))
      end as ratio
    from read_points join chapter_ends on chapter_ends.story_id = read_points.story_id
  )
  -- Only stories read in a country can rank there: reads drive the small-number rule.
  select read_points.story_id, read_points.country_code,
    read_points.points, read_points.raw_total,
    coalesce(like_points.points, 0), coalesce(comment_points.points, 0), coalesce(through.ratio, 0)
  from read_points
  left join like_points on like_points.story_id = read_points.story_id
    and like_points.country_code = read_points.country_code
  left join comment_points on comment_points.story_id = read_points.story_id
    and comment_points.country_code = read_points.country_code
  left join through on through.story_id = read_points.story_id
    and through.country_code = read_points.country_code;
$$;

/* ---------- 5. The setting now names the focus markets only ---------- */

update public.settings
set description = 'The focus markets, as two-letter codes (the launch countries, Robert, 8 Nov 2026). "Popular in" no longer reads it: it lists every country with a member (Robert, 30 Nov 2026).'
where key = 'popular_in_countries';
