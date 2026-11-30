-- PREMIUM-4, part 2: story_stats(), the numbers behind the Story stats page (Robert, 30 Nov 2026;
-- boards D22 for premium and D23 for free).
--
-- What it adds: one function the writer calls for one story or every story of theirs, for a
-- period of Romanian days, and the internal helpers it is made of. Everything is a total: no
-- reader, no user ID and no web address ever leaves the database, and every total under 5 comes
-- back as null, which the page writes as "fewer than 5" (the dashboard's rule, S1-E3-07).
-- Free writers get the free numbers (the totals, the chapters table); the deeper sections
-- (comparing periods, read-through, countries, editions, best time to publish, rates, saves,
-- where reads come from) need can_use_premium('story_stats_deep') and are null otherwise, so the
-- page never draws a made-up number.
-- Who calls it: src/features/story-stats/api/storyStats.ts. What it reads: chapter_reads and its
-- country, hour and source totals, reading_positions, chapter_likes, comments, follows,
-- library_entries, reading_list_stories, chapter_shares and paragraph_shares.

/* ---------- 1. Small helpers ---------- */

/**
 * stats_number: one total as the page shows it, with the period before when asked.
 * Inputs: now_total and before_total (raw; before_total null when there is no comparison).
 * Returns: {now, before, change}: now and before through shown_count() (null under 5), change the
 *   whole-percent difference, null when either side is under 5 so a change never points at a
 *   handful of readers. Internal: story_stats().
 */
create function public.stats_number(now_total numeric, before_total numeric)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object(
    'now', public.shown_count(now_total),
    'before', case when before_total is null then null else public.shown_count(before_total) end,
    'change', case
      when before_total is null or coalesce(now_total, 0) < 5 or before_total < 5 then null
      else round(100.0 * (now_total - before_total) / before_total)::integer end);
$$;
comment on function public.stats_number(numeric, numeric) is
  'Internal: a total with the period before and the change, null under 5 (PREMIUM-4).';
revoke execute on function public.stats_number(numeric, numeric) from public, anon, authenticated;

/**
 * stats_in_period: is this moment inside the period's Romanian days?
 * Inputs: happened_at; first_day and last_day (Romanian dates, both included).
 * Returns: true when the Romanian date of happened_at is between them (Q7: totals are kept by
 *   Romanian date). Internal: the stats helpers.
 */
create function public.stats_in_period(happened_at timestamptz, first_day date, last_day date)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select (happened_at at time zone 'Europe/Bucharest')::date between first_day and last_day;
$$;
comment on function public.stats_in_period(timestamptz, date, date) is
  'Internal: is a moment inside a period of Romanian days (PREMIUM-4).';
revoke execute on function public.stats_in_period(timestamptz, date, date) from public, anon, authenticated;

/* ---------- 2. The totals ---------- */

/**
 * stats_raw_totals: the raw totals of a period for a set of stories.
 * Inputs: story_ids (the writer's stories in scope), writer_id, first_day, last_day, and
 *   one_story (followers then count the story's followers, otherwise the writer's).
 * Returns: {reads, starters, finished, likes, comments, followers, shares} as raw numbers.
 *   starters counts readers with a place in a story's first published chapter; finished counts
 *   readers whose furthest place in a story's last published chapter is 95% or more, saved in
 *   the period. The writer's own places, likes and comments never count.
 * Internal: story_stats(), which rounds them through stats_number() before they leave.
 */
create function public.stats_raw_totals(story_ids uuid[], writer_id uuid, first_day date,
  last_day date, one_story boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with scope_chapters as (
    select chapters.id, chapters.story_id, chapters.position from public.chapters
    where chapters.story_id = any(story_ids) and chapters.deleted_at is null
  ),
  last_chapters as (
    -- Each story's last published chapter: reaching its end is "read to the end".
    select distinct on (scope_chapters.story_id) scope_chapters.id from scope_chapters
    join public.chapters on chapters.id = scope_chapters.id and chapters.status = 'published'
    order by scope_chapters.story_id, scope_chapters.position desc
  ),
  first_chapters as (
    -- Each story's first published chapter: its readers are the base of "Read to the end".
    select distinct on (scope_chapters.story_id) scope_chapters.id from scope_chapters
    join public.chapters on chapters.id = scope_chapters.id and chapters.status = 'published'
    order by scope_chapters.story_id, scope_chapters.position
  )
  select jsonb_build_object(
    'reads', (select coalesce(sum(chapter_reads.total), 0) from public.chapter_reads
      where chapter_reads.chapter_id in (select id from scope_chapters)
        and chapter_reads.read_on between first_day and last_day),
    'starters', (select count(*) from public.reading_positions
      where reading_positions.chapter_id in (select id from first_chapters)
        and reading_positions.user_id <> writer_id
        and public.stats_in_period(reading_positions.updated_at, first_day, last_day)),
    'finished', (select count(*) from public.reading_positions
      where reading_positions.chapter_id in (select id from last_chapters)
        and reading_positions.user_id <> writer_id and reading_positions.furthest_percent >= 95
        and public.stats_in_period(reading_positions.updated_at, first_day, last_day)),
    'likes', (select count(*) from public.chapter_likes
      where chapter_likes.chapter_id in (select id from scope_chapters)
        and chapter_likes.user_id <> writer_id
        and public.stats_in_period(chapter_likes.created_at, first_day, last_day)),
    'comments', (select count(*) from public.comments
      where comments.chapter_id in (select id from scope_chapters) and comments.user_id <> writer_id
        and public.comment_is_shown_to_caller(comments)
        and public.stats_in_period(comments.created_at, first_day, last_day)),
    'followers', case when one_story then
        (select count(*) from public.follows_stories
          where follows_stories.story_id = story_ids[1] and follows_stories.user_id <> writer_id
            and public.stats_in_period(follows_stories.created_at, first_day, last_day))
      else
        (select count(*) from public.follows_users
          where follows_users.followed_user_id = writer_id
            and public.stats_in_period(follows_users.created_at, first_day, last_day)) end,
    'shares', (select coalesce(sum(chapter_shares.total), 0) from public.chapter_shares
      where chapter_shares.chapter_id in (select id from scope_chapters)
        and chapter_shares.shared_on between first_day and last_day));
$$;
comment on function public.stats_raw_totals(uuid[], uuid, date, date, boolean) is
  'Internal: raw totals of a period for the writer''s stories; never leaves unrounded (PREMIUM-4).';
revoke execute on function public.stats_raw_totals(uuid[], uuid, date, date, boolean)
  from public, anon, authenticated;

/**
 * stats_totals: the five totals and shares, each with the period before when deep.
 * Inputs: story_ids, writer_id, first_day, last_day, one_story, deep (premium: compare too).
 * Returns: {reads, finished, likes, comments, followers, shares}, each {now, before, change},
 *   and finishedPercent: the share of chapter 1's readers who read to the end (board D23, "Read
 *   to the end"), null below 5 readers. The period before has the same number of days and ends
 *   the day before first_day.
 * Internal: story_stats().
 */
create function public.stats_totals(story_ids uuid[], writer_id uuid, first_day date,
  last_day date, one_story boolean, deep boolean)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  period_days integer := last_day - first_day + 1;
  now_totals jsonb := public.stats_raw_totals(story_ids, writer_id, first_day, last_day, one_story);
  before_totals jsonb;
  shaped jsonb := '{}'::jsonb;
  total_name text;
begin
  -- Step 1: the period before, only for premium ("Compare with the period before", D22).
  if deep then
    before_totals := public.stats_raw_totals(story_ids, writer_id, first_day - period_days,
      first_day - 1, one_story);
  end if;
  -- Step 2: each total rounded, with its change.
  foreach total_name in array array['reads', 'finished', 'likes', 'comments', 'followers', 'shares']
  loop
    shaped := shaped || jsonb_build_object(total_name, public.stats_number(
      (now_totals ->> total_name)::numeric, (before_totals ->> total_name)::numeric));
  end loop;
  -- Step 3: "Read to the end" as a share, never from fewer than 5 readers.
  return shaped || jsonb_build_object('finishedPercent', public.read_through_percent(
    (now_totals ->> 'starters')::numeric, (now_totals ->> 'finished')::numeric));
end;
$$;
comment on function public.stats_totals(uuid[], uuid, date, date, boolean, boolean) is
  'Internal: the Story stats totals with the period before for premium (PREMIUM-4).';
revoke execute on function public.stats_totals(uuid[], uuid, date, date, boolean, boolean)
  from public, anon, authenticated;

/* ---------- 3. Chapters and read-through ---------- */

/**
 * stats_chapters: one row per published chapter of the stories in scope, in reading order.
 * Inputs: story_ids, writer_id, first_day, last_day, deep.
 * Returns: a JSON list of {storyTitle, position, title, reads, likes, comments, likesPer100,
 *   commentsPer100}; counts through shown_count(); the rates (premium) are per 100 reads with one
 *   decimal, null when the reads or the likes or comments are under 5.
 * Internal: story_stats().
 */
create function public.stats_chapters(story_ids uuid[], writer_id uuid, first_day date,
  last_day date, deep boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with chapter_totals as (
    select stories.title as story_title, stories.created_at as story_created_at, chapters.position,
      coalesce(chapters.published_title, chapters.draft_title) as title,
      (select coalesce(sum(chapter_reads.total), 0) from public.chapter_reads
        where chapter_reads.chapter_id = chapters.id
          and chapter_reads.read_on between first_day and last_day) as reads,
      (select count(*) from public.chapter_likes
        where chapter_likes.chapter_id = chapters.id and chapter_likes.user_id <> writer_id
          and public.stats_in_period(chapter_likes.created_at, first_day, last_day)) as likes,
      (select count(*) from public.comments
        where comments.chapter_id = chapters.id and comments.user_id <> writer_id
          and public.comment_is_shown_to_caller(comments)
          and public.stats_in_period(comments.created_at, first_day, last_day)) as comments
    from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.story_id = any(story_ids) and chapters.deleted_at is null
      and chapters.status = 'published'
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'storyTitle', story_title,
      'position', position,
      'title', title,
      'reads', public.shown_count(reads),
      'likes', public.shown_count(likes),
      'comments', public.shown_count(comments),
      'likesPer100', case when deep and reads >= 5 and likes >= 5
        then round(100.0 * likes / reads, 1) end,
      'commentsPer100', case when deep and reads >= 5 and comments >= 5
        then round(100.0 * comments / reads, 1) end)
    order by story_created_at, position), '[]'::jsonb)
  from chapter_totals;
$$;
comment on function public.stats_chapters(uuid[], uuid, date, date, boolean) is
  'Internal: Story stats per chapter: reads, likes, comments and premium rates (PREMIUM-4).';
revoke execute on function public.stats_chapters(uuid[], uuid, date, date, boolean)
  from public, anon, authenticated;

/**
 * stats_read_through: how many of the period's new readers of chapter 1 reached each chapter.
 * Inputs: target_story_id (one story only), writer_id, first_day, last_day.
 * Returns: {starters, chapters: [{position, reached, percent}]}: starters are readers whose place
 *   in the first published chapter was first saved in the period; reached counts those of them
 *   with a place in that chapter, through shown_count(); percent through read_through_percent(),
 *   so it is null below 5 starters (the AC: 3 readers from chapter 4 to 5 is "fewer than 5").
 *   Only totals leave: the starters are never listed.
 * Internal: story_stats().
 */
create function public.stats_read_through(target_story_id uuid, writer_id uuid, first_day date,
  last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with published as (
    select chapters.id, chapters.position from public.chapters
    where chapters.story_id = target_story_id and chapters.deleted_at is null
      and chapters.status = 'published'
  ),
  starters as (
    select reading_positions.user_id from public.reading_positions
    where reading_positions.chapter_id = (select id from published order by position limit 1)
      and reading_positions.user_id <> writer_id
      and public.stats_in_period(reading_positions.created_at, first_day, last_day)
  ),
  reached as (
    select published.position, (select count(*) from public.reading_positions
      where reading_positions.chapter_id = published.id
        and reading_positions.user_id in (select user_id from starters)) as readers
    from published
  )
  select jsonb_build_object(
    'starters', public.shown_count((select count(*) from starters)),
    'chapters', coalesce((select jsonb_agg(jsonb_build_object(
        'position', reached.position,
        'reached', public.shown_count(reached.readers),
        'percent', public.read_through_percent((select count(*) from starters), reached.readers))
      order by reached.position) from reached), '[]'::jsonb));
$$;
comment on function public.stats_read_through(uuid, uuid, date, date) is
  'Internal: read-through per chapter for the period''s new readers, totals only (PREMIUM-4).';
revoke execute on function public.stats_read_through(uuid, uuid, date, date)
  from public, anon, authenticated;

/* ---------- 4. Where, when and how readers read ---------- */

/**
 * stats_countries: reads by the reader's profile country, the top six and the rest.
 * Inputs: story_ids, first_day, last_day.
 * Returns: a JSON list of {country, reads} (country 'other' for the rest), largest first, each
 *   through shown_count(); a country under 5 joins "other" so no small country is named.
 * Internal: story_stats().
 */
create function public.stats_countries(story_ids uuid[], first_day date, last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with by_country as (
    select chapter_reads_by_country.country_code, sum(chapter_reads_by_country.total) as reads
    from public.chapter_reads_by_country
    join public.chapters on chapters.id = chapter_reads_by_country.chapter_id
    where chapters.story_id = any(story_ids)
      and chapter_reads_by_country.read_on between first_day and last_day
    group by chapter_reads_by_country.country_code
  ),
  ranked as (
    select country_code, reads,
      row_number() over (order by reads desc, country_code) as place
    from by_country
  ),
  named as (
    select case when place <= 6 and reads >= 5 then country_code else 'other' end as country, reads
    from ranked
  ),
  grouped as (select country, sum(reads) as reads from named group by country)
  select coalesce(jsonb_agg(jsonb_build_object('country', country,
      'reads', public.shown_count(reads))
    order by (country = 'other'), reads desc, country), '[]'::jsonb)
  from grouped;
$$;
comment on function public.stats_countries(uuid[], date, date) is
  'Internal: reads by profile country, top six and other, totals only (PREMIUM-4).';
revoke execute on function public.stats_countries(uuid[], date, date) from public, anon, authenticated;

/**
 * stats_editions: reads by the language of each edition.
 * Inputs: story_ids (one story: every edition of it; every story: all the writer's stories),
 *   first_day, last_day.
 * Returns: a JSON list of {language, reads}, largest first, reads through shown_count().
 * Internal: story_stats().
 */
create function public.stats_editions(story_ids uuid[], first_day date, last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with by_language as (
    select stories.language_code, sum(chapter_reads.total) as reads
    from public.chapter_reads
    join public.chapters on chapters.id = chapter_reads.chapter_id
    join public.stories on stories.id = chapters.story_id
    where stories.id = any(story_ids) and chapter_reads.read_on between first_day and last_day
    group by stories.language_code
  )
  select coalesce(jsonb_agg(jsonb_build_object('language', language_code,
      'reads', public.shown_count(reads)) order by reads desc, language_code), '[]'::jsonb)
  from by_language;
$$;
comment on function public.stats_editions(uuid[], date, date) is
  'Internal: reads by edition language, totals only (PREMIUM-4).';
revoke execute on function public.stats_editions(uuid[], date, date) from public, anon, authenticated;

/**
 * stats_hours: reads by weekday and hour, Romanian time, for Best time to publish.
 * Inputs: story_ids, first_day, last_day.
 * Returns: a JSON list of {weekday (1 Monday to 7 Sunday), hour (0 to 23), reads} for the cells
 *   that have reads, reads through shown_count().
 * Internal: story_stats().
 */
create function public.stats_hours(story_ids uuid[], first_day date, last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with cells as (
    select extract(isodow from chapter_reads_by_hour.read_on)::integer as weekday,
      chapter_reads_by_hour.read_hour::integer as hour, sum(chapter_reads_by_hour.total) as reads
    from public.chapter_reads_by_hour
    join public.chapters on chapters.id = chapter_reads_by_hour.chapter_id
    where chapters.story_id = any(story_ids)
      and chapter_reads_by_hour.read_on between first_day and last_day
    group by 1, 2
  )
  select coalesce(jsonb_agg(jsonb_build_object('weekday', weekday, 'hour', hour,
      'reads', public.shown_count(reads)) order by weekday, hour), '[]'::jsonb)
  from cells;
$$;
comment on function public.stats_hours(uuid[], date, date) is
  'Internal: reads by weekday and hour, Romanian time, totals only (PREMIUM-4).';
revoke execute on function public.stats_hours(uuid[], date, date) from public, anon, authenticated;

/**
 * stats_sources: reads by where they started (one of six words).
 * Inputs: story_ids, first_day, last_day.
 * Returns: a JSON list of {source, reads} in the fixed order discover, search, tags, profile,
 *   shared_link, other, reads through shown_count() (0 when none).
 * Internal: story_stats().
 */
create function public.stats_sources(story_ids uuid[], first_day date, last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_agg(jsonb_build_object('source', known.source,
      'reads', public.shown_count(coalesce((select sum(chapter_reads_by_source.total)
        from public.chapter_reads_by_source
        join public.chapters on chapters.id = chapter_reads_by_source.chapter_id
        where chapters.story_id = any(story_ids)
          and chapter_reads_by_source.read_source = known.source
          and chapter_reads_by_source.read_on between first_day and last_day), 0)))
    order by known.place)
  from unnest(array['discover', 'search', 'tags', 'profile', 'shared_link', 'other'])
    with ordinality as known(source, place);
$$;
comment on function public.stats_sources(uuid[], date, date) is
  'Internal: reads by where they started, six words, totals only (PREMIUM-4).';
revoke execute on function public.stats_sources(uuid[], date, date) from public, anon, authenticated;

/**
 * stats_saves: how often readers kept or passed on the stories in the period.
 * Inputs: story_ids, writer_id, first_day, last_day.
 * Returns: {bookshelves, savedForLater, library, shares, quoteCards}, each through shown_count():
 *   added to a bookshelf, put on Saved for later, put on Reading in the Library, links shared,
 *   quote cards shared. The writer's own saves never count.
 * Internal: story_stats().
 */
create function public.stats_saves(story_ids uuid[], writer_id uuid, first_day date, last_day date)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'bookshelves', public.shown_count((select count(*) from public.reading_list_stories
      where reading_list_stories.story_id = any(story_ids) and reading_list_stories.user_id <> writer_id
        and public.stats_in_period(reading_list_stories.created_at, first_day, last_day))),
    'savedForLater', public.shown_count((select count(*) from public.library_entries
      where library_entries.story_id = any(story_ids) and library_entries.user_id <> writer_id
        and library_entries.shelf = 'saved'
        and public.stats_in_period(library_entries.created_at, first_day, last_day))),
    'library', public.shown_count((select count(*) from public.library_entries
      where library_entries.story_id = any(story_ids) and library_entries.user_id <> writer_id
        and library_entries.shelf = 'reading'
        and public.stats_in_period(library_entries.created_at, first_day, last_day))),
    'shares', public.shown_count((select coalesce(sum(chapter_shares.total), 0)
      from public.chapter_shares join public.chapters on chapters.id = chapter_shares.chapter_id
      where chapters.story_id = any(story_ids)
        and chapter_shares.shared_on between first_day and last_day)),
    'quoteCards', public.shown_count((select coalesce(sum(paragraph_shares.total), 0)
      from public.paragraph_shares join public.chapters on chapters.id = paragraph_shares.chapter_id
      where chapters.story_id = any(story_ids)
        and paragraph_shares.shared_on between first_day and last_day)));
$$;
comment on function public.stats_saves(uuid[], uuid, date, date) is
  'Internal: bookshelves, Saved for later, Library, shares and quote cards, totals only (PREMIUM-4).';
revoke execute on function public.stats_saves(uuid[], uuid, date, date) from public, anon, authenticated;

/* ---------- 5. story_stats() ---------- */

/**
 * stats_story_scope: the stories a Story stats request covers.
 * Inputs: writer_id; story_slug (null for every story of the writer).
 * Returns: {storyIds, editionIds}: the story, or every live story of the writer; editionIds adds
 *   the story's other language editions (TRANSLATE-1a) for "Language editions". Both empty when
 *   the slug isn't one of the writer's live stories.
 * Internal: story_stats().
 */
create function public.stats_story_scope(writer_id uuid, story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with asked as (
    select stories.id, coalesce(stories.edition_of_story_id, stories.id) as first_edition_id
    from public.stories
    where stories.user_id = writer_id and stories.deleted_at is null
      and (story_slug is null or stories.slug = story_slug)
  )
  select jsonb_build_object(
    'storyIds', coalesce((select jsonb_agg(asked.id) from asked), '[]'::jsonb),
    'editionIds', case when story_slug is null
      then coalesce((select jsonb_agg(asked.id) from asked), '[]'::jsonb)
      else coalesce((select jsonb_agg(stories.id) from public.stories
        where stories.user_id = writer_id and stories.deleted_at is null
          and coalesce(stories.edition_of_story_id, stories.id)
            in (select asked.first_edition_id from asked)), '[]'::jsonb) end);
$$;
comment on function public.stats_story_scope(uuid, text) is
  'Internal: the writer''s stories (and editions) a Story stats request covers (PREMIUM-4).';
revoke execute on function public.stats_story_scope(uuid, text) from public, anon, authenticated;

/**
 * story_stats(): the numbers for the Story stats page, for the writer only.
 *
 * @param story_slug - one of the caller's stories, or null for every story of theirs
 * @param first_day - the period's first Romanian day
 * @param last_day - the period's last Romanian day (included)
 * @returns {outcome 'ok', deep, totals, chapters, readThrough, countries, editions, hours,
 *   sources, saves}, or {outcome 'not_found'} for a story that isn't the caller's (staff
 *   included: the stats are the writer's). deep is can_use_premium('story_stats_deep'); without
 *   it, the period before, the rates and every premium section are null. readThrough is for one
 *   story only.
 * @raises insufficient_privilege when signed out; invalid_parameter_value for a period that
 *   ends before it starts or runs longer than ten years
 */
create function public.story_stats(story_slug text, first_day date, last_day date)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  scope jsonb;
  story_ids uuid[];
  edition_ids uuid[];
  one_story boolean := story_slug is not null;
  deep boolean;
begin
  -- Step 1: signed in, and a period that makes sense.
  if caller_id is null then
    raise exception 'Sign in to see your stats.' using errcode = 'insufficient_privilege';
  end if;
  if first_day is null or last_day is null or last_day < first_day or last_day - first_day > 3660 then
    raise exception 'Choose a period.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: only the writer's own stories; anyone else's is "not found".
  scope := public.stats_story_scope(caller_id, story_slug);
  select array_agg(value::uuid) into story_ids from jsonb_array_elements_text(scope -> 'storyIds');
  select array_agg(value::uuid) into edition_ids from jsonb_array_elements_text(scope -> 'editionIds');
  if story_ids is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 3: the free numbers, then the premium sections when the writer may see them.
  deep := public.can_use_premium('story_stats_deep');
  return jsonb_build_object(
    'outcome', 'ok',
    'deep', deep,
    'totals', public.stats_totals(story_ids, caller_id, first_day, last_day, one_story, deep),
    'chapters', public.stats_chapters(story_ids, caller_id, first_day, last_day, deep),
    'readThrough', case when deep and one_story
      then public.stats_read_through(story_ids[1], caller_id, first_day, last_day) end,
    'countries', case when deep then public.stats_countries(story_ids, first_day, last_day) end,
    'editions', case when deep then public.stats_editions(edition_ids, first_day, last_day) end,
    'hours', case when deep then public.stats_hours(story_ids, first_day, last_day) end,
    'sources', case when deep then public.stats_sources(story_ids, first_day, last_day) end,
    'saves', case when deep then public.stats_saves(story_ids, caller_id, first_day, last_day) end);
end;
$$;

comment on function public.story_stats(text, date, date) is
  'The Story stats page for the writer: totals only, null under 5, premium sections only with story_stats_deep (PREMIUM-4).';

revoke execute on function public.story_stats(text, date, date) from public, anon;
grant execute on function public.story_stats(text, date, date) to authenticated;
