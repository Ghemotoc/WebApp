-- NEWLOOK-3c (Writers' hub details, board A03 of the website new look, approved by Robert on
-- 4 Dec 2026, 19:39 UTC): the parts of the hub's side column the first pass left out.
--
-- What it adds:
-- 1. writer_spotlights.interview_url: the optional "Read the interview" link staff add to the
--    writer of the week, set through admin_set_writer_spotlight_interview() (logged);
-- 2. admin_writer_spotlights() returns the link, so Staff › Hub shows and edits it;
-- 3. writers_hub_spotlight() returns the writer's main category, their number of live stories and
--    the interview link ("Poetry · 3 stories", "Read the interview" on the board);
-- 4. my_week_numbers() adds the comments left on a paragraph and the followers in total
--    ("38 notes, 18 on paragraphs", "+9 followers, 147 in total");
-- 5. my_story_readers_waiting(): readers who finished the last chapter of one of the caller's
--    stories, for "3 readers waiting" on the Writing card.
-- Every other person's number keeps the "fewer than 5" rule (S1-E3-07 criterion 2), so the board's
-- "3 readers waiting" reads "fewer than 5 readers waiting" (docs/board-fixes.md).
-- Robert, 5 Dec 2026, 17:03 UTC: build every feature the boards show, backend included, and let
-- staff arrange it from the staff site.
-- Who calls it: the hub's hooks (useHubSpotlight, useHubWeek, useReadersWaiting) and Staff › Hub.

/* ---------- 1. The interview link on a writer-of-the-week pick ---------- */

alter table public.writer_spotlights
  add column interview_url text,
  -- A secure web address only, short enough for a link; nothing else may be stored here.
  add constraint writer_spotlights_interview_url_is_https check (
    interview_url is null
    or (interview_url ~ '^https://[^\s]+$' and char_length(interview_url) <= 500)
  );

comment on column public.writer_spotlights.interview_url is
  'Optional https address of an interview with the writer, shown as "Read the interview" on the Writers'' hub (NEWLOOK-3c, board A03).';

/**
 * admin_set_writer_spotlight_interview: staff add, change or clear the interview link of one
 * writer-of-the-week pick.
 * Inputs: the pick's ID and the link (blank or null clears it).
 * Returns: true when the pick was found and changed.
 * Errors: 42501 without the contests area; 23514 for a link that isn't an https address of at
 * most 500 characters.
 * Flow: Staff › Hub › Writer of the week → this → writer_spotlights, audit log.
 */
create function public.admin_set_writer_spotlight_interview(spotlight_id uuid, link text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  cleaned text := nullif(btrim(coalesce(link, '')), '');
  previous_row public.writer_spotlights;
  saved public.writer_spotlights;
begin
  -- Step 1: staff with the contests area only (the server decides, architecture 1.8.1).
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can change the writer of the week.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a link must be a secure web address; the table's check says the same.
  if cleaned is not null and (cleaned !~ '^https://[^\s]+$' or char_length(cleaned) > 500) then
    raise exception 'The interview link must start with https:// and be at most 500 characters.'
      using errcode = 'check_violation', hint = 'bad_link';
  end if;
  -- Step 3: the pick, if it is still there.
  select * into previous_row from public.writer_spotlights
  where writer_spotlights.id = spotlight_id and writer_spotlights.deleted_at is null;
  if previous_row.id is null then
    return false;
  end if;
  update public.writer_spotlights
  set interview_url = cleaned, updated_by_user_id = (select auth.uid()), updated_at = now()
  where writer_spotlights.id = previous_row.id
  returning * into saved;
  -- Step 4: the audit log, in the same transaction, with the link before and after.
  perform public.log_staff_action('writer_spotlight.interview', 'writer_spotlights', saved.id::text, saved.user_id,
    null, jsonb_build_object('interview_url', previous_row.interview_url),
    jsonb_build_object('interview_url', saved.interview_url));
  return true;
end;
$$;

comment on function public.admin_set_writer_spotlight_interview(uuid, text) is
  'Contest staff add, change or clear the interview link of a writer-of-the-week pick; logged (NEWLOOK-3c, board A03).';

revoke all on function public.admin_set_writer_spotlight_interview(uuid, text) from public;
grant execute on function public.admin_set_writer_spotlight_interview(uuid, text) to authenticated;

/* ---------- 2. Staff see the link ---------- */

-- The answer gains a column, so the function is dropped and made again.
drop function public.admin_writer_spotlights();

/**
 * admin_writer_spotlights: the last 30 writer-of-the-week picks for Staff › Hub.
 * Returns: one row per pick with the writer's handle and name, the first day, staff's lines, the
 * writer's answer and the interview link.
 * Errors: 42501 without the contests area.
 */
create function public.admin_writer_spotlights()
returns table (
  spotlight_id uuid, handle text, display_name text, starts_on date,
  reason_ro text, reason_en text, answer text, interview_url text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('contests', 'view') then
    raise exception 'Only contest staff can see the picks.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select writer_spotlights.id, profiles.handle,
      public.display_name(profiles.handle, profiles.pen_name),
      writer_spotlights.starts_on, writer_spotlights.reason_ro, writer_spotlights.reason_en,
      public.writer_spotlight_answer(writer_spotlights),
      writer_spotlights.interview_url
    from public.writer_spotlights
    join public.profiles on profiles.id = writer_spotlights.user_id
    where writer_spotlights.deleted_at is null
    order by writer_spotlights.starts_on desc
    limit 30;
end;
$$;

comment on function public.admin_writer_spotlights() is
  'Contest staff list the writer-of-the-week picks with each writer''s answer and interview link (GAPS-12e, NEWLOOK-3c).';

revoke all on function public.admin_writer_spotlights() from public;
grant execute on function public.admin_writer_spotlights() to authenticated;

/* ---------- 3. The hub's card: category, stories and the interview ---------- */

/**
 * writer_live_works: how many live works a writer has and the category most of them are in.
 * A live work is a story readers can open: not deleted, public, not only for a class, not
 * moderated away, with a chapter readers can open; a language edition counts with its original.
 * Inputs: the writer's ID.
 * Returns: the number of works and the main category's slug (null with no live work; a tie goes
 * to the category listed first, as the shelves order them).
 * Flow: writers_hub_spotlight() → this.
 */
create function public.writer_live_works(writer_id uuid)
returns table (work_count integer, main_category_slug text)
language sql
stable
security definer
set search_path = ''
as $$
  with live as (
    select stories.category_id from public.stories
    where stories.user_id = writer_id
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
      and stories.edition_of_story_id is null
      and not public.is_moderated_away('story', stories.id)
      and public.story_has_readable_chapter(stories.id)
  )
  select
    (select count(*)::integer from live),
    (select categories.slug from live
      join public.categories on categories.id = live.category_id
      group by categories.slug, categories.position
      order by count(*) desc, categories.position
      limit 1);
$$;

comment on function public.writer_live_works(uuid) is
  'Internal: a writer''s number of live works and the category most of them are in (NEWLOOK-3c, board A03).';

revoke all on function public.writer_live_works(uuid) from public;

-- The answer gains columns, so the function is dropped and made again.
drop function public.writers_hub_spotlight();

/**
 * writers_hub_spotlight: this week's writer of the week for the Writers' hub.
 * Returns: at most one row: handle, name, staff's lines, whether it is the caller, the main
 * category's slug, the number of live works and the interview link. Only once the writer agreed,
 * while the account is active and adult, with blocks respected (GAPS-12e).
 * Errors: none; a signed-out caller gets no row.
 */
create function public.writers_hub_spotlight()
returns table (
  handle text, display_name text, reason_ro text, reason_en text, is_me boolean,
  category_slug text, story_count integer, interview_url text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    profiles.handle,
    public.display_name(profiles.handle, profiles.pen_name),
    writer_spotlights.reason_ro,
    writer_spotlights.reason_en,
    -- The picked writer sees their own card without Follow.
    profiles.id = (select auth.uid()),
    works.main_category_slug,
    works.work_count,
    writer_spotlights.interview_url
  from public.writer_spotlights
  join public.profiles on profiles.id = writer_spotlights.user_id
  cross join lateral public.writer_live_works(profiles.id) as works
  where (select auth.uid()) is not null
    and writer_spotlights.deleted_at is null
    -- The writer's agreement comes first (GAPS-12 brief).
    and writer_spotlights.agreed_at is not null
    -- Its 7 days, the first and the last included.
    and public.romania_today() between writer_spotlights.starts_on and writer_spotlights.starts_on + 6
    -- A deleted, suspended or banned account is never put forward.
    and profiles.deleted_at is null
    and public.account_state(profiles.id) = 'active'
    -- Adults only (architecture 1.10: under-18s are private by default).
    and public.age_band_of(profiles.id) = '18_plus'
    -- Blocks are respected (CLAUDE.md rule 6).
    and not public.is_blocked_with(profiles.id)
  order by writer_spotlights.starts_on desc
  limit 1;
$$;

comment on function public.writers_hub_spotlight() is
  'This week''s writer of the week with their main category, live works and interview link, only once the writer agreed and while the account is active and adult; blocks respected (GAPS-12e, NEWLOOK-3c).';

revoke all on function public.writers_hub_spotlight() from public;
grant execute on function public.writers_hub_spotlight() to authenticated;

/* ---------- 4. This week: comments on a paragraph, followers in total ---------- */

/**
 * my_week_numbers: the signed-in writer's last 7 days for "This week".
 * Returns: chapters posted (exact), reads, comments, comments left on a paragraph, new followers
 * and followers in total; every number about other people is null when it comes from fewer
 * than 5 (S1-E3-07 criterion 2).
 * Errors: 42501 when signed out.
 */
create or replace function public.my_week_numbers()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  since timestamptz := now() - interval '7 days';
  chapters_posted integer;
  totals record;
  paragraph_comments integer;
  new_followers integer;
  all_followers integer;
begin
  -- Step 1: only a signed-in writer has a week.
  if caller_id is null then
    raise exception 'Log in to see your numbers.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: chapters the writer published for the first time in the last 7 days that readers
  -- can still open (a chapter taken back to draft or deleted since doesn't count).
  select count(*)::integer into chapters_posted
  from public.chapters
  join public.stories on stories.id = chapters.story_id
  where stories.user_id = caller_id
    and stories.deleted_at is null
    and chapters.deleted_at is null
    and chapters.status = 'published'
    and chapters.first_published_at >= since;
  -- Step 3: reads and comments, from the same per-chapter totals the dashboard uses, so the
  -- two screens never disagree (the writer's own comments and hidden comments don't count).
  select coalesce(sum(numbers.reads), 0) as reads, coalesce(sum(numbers.comments), 0) as comments
  into totals
  from public.writer_chapter_numbers(caller_id, since) as numbers;
  -- Step 4: of those comments, the ones left on a paragraph (board A03: "18 on paragraphs"),
  -- counted by the same rules as Step 3.
  select count(*)::integer into paragraph_comments
  from public.comments
  join public.chapters on chapters.id = comments.chapter_id
  join public.stories on stories.id = chapters.story_id
  where stories.user_id = caller_id
    and stories.deleted_at is null
    and chapters.deleted_at is null
    and comments.user_id <> caller_id
    and comments.paragraph_key is not null
    and comments.created_at >= since
    and public.comment_is_shown_to_caller(comments);
  -- Step 5: people who started following the writer in the last 7 days, and everyone who does.
  select count(*) filter (where follows_users.created_at >= since)::integer, count(*)::integer
  into new_followers, all_followers
  from public.follows_users
  where follows_users.followed_user_id = caller_id;
  -- Step 6: the answer, with other people's numbers rounded by the "fewer than 5" rule.
  return jsonb_build_object(
    'chapters_posted', chapters_posted,
    'reads', public.shown_count(totals.reads),
    'comments', public.shown_count(totals.comments),
    'paragraph_comments', public.shown_count(paragraph_comments),
    'followers', public.shown_count(new_followers),
    'followers_total', public.shown_count(all_followers)
  );
end;
$$;

comment on function public.my_week_numbers() is
  'The signed-in writer''s last 7 days: chapters posted (exact), reads, comments, comments on a paragraph, new followers and followers in total (null when from fewer than 5) (GAPS-12b, NEWLOOK-3c).';

/* ---------- 5. Readers waiting for the next chapter ---------- */

/**
 * my_story_readers_waiting: how many readers finished the last chapter readers can open of one of
 * the caller's stories, so they are waiting for the next one (board A03's Writing card).
 * Inputs: the story's slug; it must be the caller's own story.
 * Returns: the number, 0 when nobody finished it or the story has no live chapter, or null when it
 * comes from fewer than 5 readers (S1-E3-07 criterion 2). The writer never counts.
 * Errors: 42501 when signed out; a slug that isn't the caller's story answers 0, never another
 * writer's number.
 */
create function public.my_story_readers_waiting(story_slug text)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  last_chapter_id uuid;
  waiting integer;
begin
  -- Step 1: only a signed-in writer asks about their own story.
  if caller_id is null then
    raise exception 'Log in to see your numbers.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the story's last chapter readers can open, by its place in the story.
  select chapters.id into last_chapter_id
  from public.chapters
  join public.stories on stories.id = chapters.story_id
  where stories.slug = story_slug
    and stories.user_id = caller_id
    and stories.deleted_at is null
    and chapters.deleted_at is null
    and chapters.status = 'published'
    and not public.is_moderated_away('chapter', chapters.id)
  order by chapters.position desc
  limit 1;
  if last_chapter_id is null then
    return 0;
  end if;
  -- Step 3: readers who got to its end (95 %, the same "finished" as the dashboard, IDEAS-2d).
  select count(*)::integer into waiting
  from public.reading_positions
  where reading_positions.chapter_id = last_chapter_id
    and reading_positions.user_id <> caller_id
    and reading_positions.furthest_percent >= 95;
  return public.shown_count(waiting);
end;
$$;

comment on function public.my_story_readers_waiting(text) is
  'Readers who finished the last live chapter of one of the caller''s stories, null when from fewer than 5 (NEWLOOK-3c, board A03).';

revoke all on function public.my_story_readers_waiting(text) from public;
grant execute on function public.my_story_readers_waiting(text) to authenticated;
