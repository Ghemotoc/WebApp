/*
 * NEWLOOK-5b (boards B02, B04, B05 and B06 of the website new look, approved by Robert, 4 Dec
 * 2026): the reader's paper is White until the reader picks another, and the chapter's counts
 * carry what the boards draw at the chapter's end and on the paragraph notes.
 *
 * Board B04 draws White as the chosen paper, and B02 and B18 draw the chapter straight on the
 * white page; Sepia was the default since BOOKS B04 (user story 2.4). The board wins
 * (CLAUDE.md, Designs; docs/board-fixes.md).
 *
 * What it does:
 *   1. reading_settings.paper defaults to 'white', and the enum's comment says so.
 *   2. save_reading_settings() falls back to White for a null paper. Same signature, so create or
 *      replace keeps its grants and comment.
 *   3. paragraph_comment_counts() adds three facts (same signature, so its grants stay):
 *      - answered: the paragraphs where the writer answered (board B02's raspberry dot on the
 *        note count, "the writer answered");
 *      - chapter_comments: the chapter's own comments the caller may read, those on no paragraph
 *        (B02 and B05's "Chapter comments · 86" and the meta line's "86 comments");
 *      - readers_reached_end: everyone who finished the chapter (chapter_finishes, daily totals),
 *        or null under 5, the small-number rule of every count (B05's "1,240 readers reached the
 *        end").
 * Saved rows keep the paper their reader saved: nothing is moved.
 * Privacy: no new data. The answered paragraphs say only that the writer wrote there, which the
 * comments already show; the finishes are a total, never who.
 * Who calls it: src/features/reading/api/readingSettings.ts (defaultReadingSettings mirrors it)
 * and src/features/reading/api/paragraphComments.ts.
 * Tests: supabase/tests/database/180-reading-settings.test.sql and
 * 481-newlook-5b-chapter-end-counts.test.sql.
 */

/* ---------- 1. The default ---------- */

alter table public.reading_settings
  alter column paper set default 'white';
comment on type public.reading_paper is
  'The colour of the paper the chapter is read on: white (the default), sepia (the story paper), grey or black (BOOKS B04; NEWLOOK-5b).';

/* ---------- 2. Saving with no paper ---------- */

/*
 * save_reading_settings: keeps the caller's reading settings (S1-E4-02; IDEAS-1 part a; CALM-5;
 * BOOKS B04; WIDE-1; NEWLOOK-5b's White default).
 * Inputs: the font, the text size (null to follow the device), the line spacing, the line width
 *   and the paper (null for White); then Night by the clock (on or off), its two times (null
 *   until set), the reading ruler (on or off), where the minutes left show ('bar' or 'page') and
 *   whether the side panel shows (true or false). Every value is saved as given, so the panel
 *   always sends the whole set.
 * Returns: nothing.
 * Errors: 42501 when signed out; 23514 (check_violation) for a size outside 14 to 28 or a
 *   time_left that is neither 'bar' nor 'page'.
 * Flow: the reader's settings bar or Settings > Reading → this function → reading_settings, read
 *   back by the reader's query on every device.
 */
create or replace function public.save_reading_settings(
  wanted_font public.reading_font,
  wanted_text_size smallint,
  wanted_line_spacing public.reading_line_spacing,
  wanted_line_width public.reading_line_width,
  wanted_paper public.reading_paper,
  wanted_night_by_clock boolean default false,
  wanted_night_from time default null,
  wanted_night_until time default null,
  wanted_reading_ruler boolean default false,
  wanted_time_left text default 'bar',
  wanted_side_panel boolean default true
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
begin
  -- Step 1: only a signed-in reader has settings to keep.
  if caller is null then
    raise exception 'Log in to save your reading settings.' using errcode = '42501';
  end if;
  -- Step 2: one row per reader, replaced as a whole. A null paper falls back to White and a null
  -- side panel to shown, the defaults; the column's check refuses any time_left other than
  -- 'bar' or 'page'.
  insert into public.reading_settings (user_id, font, text_size, line_spacing, line_width, paper,
    night_by_clock, night_from, night_until, reading_ruler, time_left, side_panel)
  values (caller, wanted_font, wanted_text_size, wanted_line_spacing, wanted_line_width,
    coalesce(wanted_paper, 'white'), coalesce(wanted_night_by_clock, false), wanted_night_from,
    wanted_night_until, coalesce(wanted_reading_ruler, false), coalesce(wanted_time_left, 'bar'),
    coalesce(wanted_side_panel, true))
  on conflict (user_id) do update
    set font = excluded.font,
        text_size = excluded.text_size,
        line_spacing = excluded.line_spacing,
        line_width = excluded.line_width,
        paper = excluded.paper,
        night_by_clock = excluded.night_by_clock,
        night_from = excluded.night_from,
        night_until = excluded.night_until,
        reading_ruler = excluded.reading_ruler,
        time_left = excluded.time_left,
        side_panel = excluded.side_panel;
end;
$$;

/* ---------- 3. The chapter's counts ---------- */

/*
 * chapter_readers_reached_end: how many readers finished a chapter, all days together, or null
 * while it is fewer than 5 (the small-number rule, S1-E3-07).
 * Input: the chapter's ID. Returns: the total, or null. Internal: called by
 * paragraph_comment_counts(), which checked the caller may read the chapter.
 */
create or replace function public.chapter_readers_reached_end(target_chapter_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case when total >= 5 then total end
  from (
    select coalesce(sum(finishes.total), 0)::integer as total
    from public.chapter_finishes as finishes
    where finishes.chapter_id = target_chapter_id
  ) as summed;
$$;

comment on function public.chapter_readers_reached_end(uuid) is
  'Internal: readers who finished a chapter, or null under 5 (NEWLOOK-5b).';
revoke all on function public.chapter_readers_reached_end(uuid) from public, anon, authenticated;

/*
 * paragraph_comment_counts: how many comments each paragraph has, how many are on an earlier
 * version, the chosen words with their counts (S1-E6-06, READER-SELECT), and since NEWLOOK-5b
 * the paragraphs the writer answered on, the chapter's own comments and the readers who reached
 * the end. Never a user ID.
 * Inputs: the story's slug and the chapter's code. Returns: the counts as jsonb, or null when the
 * caller may not read the chapter. Where it fits: the reader's notes and the chapter's end
 * (src/features/reading/api/paragraphComments.ts).
 */
create or replace function public.paragraph_comment_counts(story_slug text, chapter_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  chapter public.chapters;
  story public.stories;
  answer jsonb;
begin
  -- Step 1: the chapter, if the caller may read it, and its story's comments switch.
  select * into chapter from public.readable_chapter(story_slug, chapter_code);
  if chapter.id is null then
    return null;
  end if;
  select * into story from public.stories where stories.id = chapter.story_id;
  if not story.comments_enabled then
    return jsonb_build_object('comments_enabled', false, 'paragraphs', '[]'::jsonb, 'earlier', 0,
      'parts', '[]'::jsonb, 'answered', '[]'::jsonb, 'chapter_comments', 0,
      'readers_reached_end', public.chapter_readers_reached_end(chapter.id));
  end if;
  -- Step 2: each comment the caller may read, placed on the paragraph it shows on today.
  with shown as (
    select comments.*
    from public.comments
    where comments.chapter_id = chapter.id
      and comments.paragraph_key is not null
      and public.comment_is_shown_to_caller(comments)
  ),
  placed as (
    select public.paragraph_now(chapter.published_body, shown.paragraph_key, shown.paragraph_number) as block,
           shown.user_id = story.user_id as is_writer
    from shown
  ),
  counted as (
    select placed.block, count(*)::integer as total from placed where placed.block is not null group by placed.block
  ),
  -- Step 3: the chosen words still in the text, each set counted once with its replies.
  parts as (
    select public.paragraph_now(chapter.published_body, shown.paragraph_key, shown.paragraph_number) as block,
           public.paragraph_now(chapter.published_body, shown.quote_end_key, shown.quote_end_block) as end_block,
           shown.quote_start_offset as start_offset, shown.quote_end_offset as end_offset,
           shown.quote_text as quote, count(*)::integer as total
    from shown
    where shown.quote_text is not null and public.quote_still_there(chapter.published_body, shown)
    group by 1, 2, 3, 4, 5
  )
  -- Step 4: the counts by paragraph, the earlier-version ones, the parts, the paragraphs the
  -- writer answered on, the chapter's own comments, the readers at the end and, during a pause
  -- (CALM-8), its end.
  select jsonb_build_object(
    'comments_enabled', true,
    'paragraphs', coalesce((select jsonb_agg(jsonb_build_object('block', counted.block, 'count', counted.total)
                              order by counted.block) from counted), '[]'::jsonb),
    'earlier', (select count(*)::integer from placed where placed.block is null),
    'parts', coalesce((select jsonb_agg(jsonb_build_object('block', parts.block, 'end_block', parts.end_block,
                         'start_offset', parts.start_offset, 'end_offset', parts.end_offset,
                         'quote', parts.quote, 'count', parts.total)
                         order by parts.block, parts.start_offset, parts.end_block, parts.end_offset)
                       from parts), '[]'::jsonb),
    'answered', coalesce((select jsonb_agg(distinct placed.block order by placed.block)
                          from placed where placed.block is not null and placed.is_writer), '[]'::jsonb),
    'chapter_comments', (select count(*)::integer from public.comments
                         where comments.chapter_id = chapter.id
                           and comments.paragraph_key is null
                           and public.comment_is_shown_to_caller(comments)),
    'readers_reached_end', public.chapter_readers_reached_end(chapter.id))
    || public.comment_pause_json(story)
  into answer;
  return answer;
end;
$$;

comment on function public.paragraph_comment_counts(text, text) is
  'How many comments each paragraph has, how many are on an earlier version, the chosen words with their counts, the paragraphs the writer answered on, the chapter''s own comments and the readers who reached the end; never a user ID (S1-E6-06, READER-SELECT, NEWLOOK-5b).';
