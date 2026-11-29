/*
 * WIDE-1: the reader's side panel can be hidden (board B18-ReaderWide, approved by Robert,
 * 27 Nov 2026, 17:47 UTC: "much better - send to builder").
 *
 * What it does:
 *   1. reading_settings.side_panel: whether the side column (About this story, the panels and the
 *      box advert) shows beside the paper on a wide screen. True (the default) keeps today's
 *      reader; false centres the paper, Reading settings open as a small panel under Aa, and
 *      About this story and the box advert follow the comments, as on a narrower screen.
 *   2. save_reading_settings() takes it as its last argument, wanted_side_panel, defaulting to
 *      true, so every older call keeps working. Postgres can't add an argument with
 *      create or replace, so the function is dropped and made again with its grants and comment.
 * Privacy: side_panel is the reader's own setting, read only by its owner (policy
 *   reading_settings_select_own). Download my data exports the whole reading_settings row, so the
 *   new column is in it with no change; account deletion already removes the row.
 * Who calls it: src/features/reading/api/readingSettings.ts.
 * Tests: supabase/tests/database/180-reading-settings.test.sql.
 */

/* ---------- 1. Whether the side panel shows ---------- */

alter table public.reading_settings
  add column side_panel boolean not null default true;

comment on column public.reading_settings.side_panel is
  'Whether the reader''s side column shows beside the paper on a wide screen (true, the default) or is hidden so the paper sits in the middle (false). WIDE-1, board B18-ReaderWide.';

/* ---------- 2. Saving it ---------- */

drop function public.save_reading_settings(
  public.reading_font, smallint, public.reading_line_spacing, public.reading_line_width,
  public.reading_paper, boolean, time, time, boolean, text);

/*
 * save_reading_settings: keeps the caller's reading settings (S1-E4-02; IDEAS-1 part a; CALM-5;
 * BOOKS B04; WIDE-1).
 * Inputs: the font, the text size (null to follow the device), the line spacing, the line width
 *   and the paper; then Night by the clock (on or off), its two times (null until set), the
 *   reading ruler (on or off), where the minutes left show ('bar' or 'page') and whether the side
 *   panel shows (true or false). Every value is saved as given, so the panel always sends the
 *   whole set.
 * Returns: nothing.
 * Errors: 42501 when signed out; 23514 (check_violation) for a size outside 14 to 28 or a
 *   time_left that is neither 'bar' nor 'page'.
 * Flow: the reader's settings panel or the bar's side panel button → this function →
 *   reading_settings, read back by the panel's query on every device.
 */
create function public.save_reading_settings(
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
  -- Step 2: one row per reader, replaced as a whole. A null paper falls back to Sepia and a null
  -- side panel to shown, the defaults; the column's check refuses any time_left other than
  -- 'bar' or 'page'.
  insert into public.reading_settings (user_id, font, text_size, line_spacing, line_width, paper,
    night_by_clock, night_from, night_until, reading_ruler, time_left, side_panel)
  values (caller, wanted_font, wanted_text_size, wanted_line_spacing, wanted_line_width,
    coalesce(wanted_paper, 'sepia'), coalesce(wanted_night_by_clock, false), wanted_night_from,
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
comment on function public.save_reading_settings is
  'Keeps the caller''s reading settings for every device (S1-E4-02; IDEAS-1 part a; CALM-5 time_left; BOOKS B04 paper; WIDE-1 side_panel).';

revoke all on function public.save_reading_settings from public, anon;
grant execute on function public.save_reading_settings to authenticated;
