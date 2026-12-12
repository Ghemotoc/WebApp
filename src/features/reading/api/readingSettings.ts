/**
 * Reads and saves the reader's reading settings (story S1-E4-02; board 3.5 Reader), with the
 * reading comfort settings of IDEAS-1 part a: Night by the clock (IDEA-20261031-7) and the
 * reading ruler (IDEA-20261031-8), the Paper of BOOKS B04 (user story 2.4, board
 * B04-ReaderSettings), which replaced the Light, Sepia and Night themes, and the side panel's
 * Show or Hide of WIDE-1 (board B18-ReaderWide).
 *
 * Who calls it: hooks/useReadingSettings.ts, for the reader's settings panel and the chapter text.
 * What it calls next: the reading_settings table (the caller's own row only, by row-level
 * security) and save_reading_settings() (supabase/migrations/…_s1_e4_02_reading_settings.sql).
 */
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The font choices, generated from the database's enum. */
export type ReadingFont = Database['public']['Enums']['reading_font'];
/** The line spacing choices. */
export type ReadingLineSpacing = Database['public']['Enums']['reading_line_spacing'];
/** The line width choices. */
export type ReadingLineWidth = Database['public']['Enums']['reading_line_width'];
/** The paper the chapter is read on: White (the default, NEWLOOK-5b), Sepia, Grey or Black (BOOKS B04). */
export type ReadingPaper = Database['public']['Enums']['reading_paper'];

/**
 * Where the minutes left in a chapter show (CALM-5; Robert, 20 Nov 2026, 12:28 UTC): 'bar' at the
 * end of the chapter bar's meta line (the default), or 'page' as the floating pill at the foot.
 * The database keeps it as text with a check constraint (reading_settings_time_left_choice), so
 * there is no generated enum to read; these are the constraint's two values.
 */
export type ReadingTimeLeftPlace = 'bar' | 'page';

/** One reader's settings. */
export interface ReadingSettings {
  font: ReadingFont;
  /** 14 to 28 px, or null to follow the device's own text size. */
  textSize: number | null;
  lineSpacing: ReadingLineSpacing;
  lineWidth: ReadingLineWidth;
  paper: ReadingPaper;
  /** Night by the clock: show chapters on Black paper between the two times below. */
  nightByClock: boolean;
  /** When Night by the clock starts, "HH:MM" on the device's clock, or null until the reader sets it. */
  nightFrom: string | null;
  /** When it ends, "HH:MM"; earlier than nightFrom means past midnight. Null until set. */
  nightUntil: string | null;
  /** The reading ruler: a soft band over the line being read. */
  readingRuler: boolean;
  /** Where the minutes left show (CALM-5). */
  timeLeft: ReadingTimeLeftPlace;
  /**
   * Whether Contents, Characters and paragraph notes open in the 360 px column from 1024 px
   * (WIDE-1; boards B03 and B18): true by default; false opens them in a pop-over under the bar.
   */
  sidePanel: boolean;
}

/** What a reader has before choosing anything: the database's defaults (reading_settings). */
export const defaultReadingSettings: ReadingSettings = {
  // Literata, the story font, as the simplified design's paper draws it (CALM-5, handover Step 3).
  font: 'serif',
  textSize: null,
  lineSpacing: 'normal',
  lineWidth: 'medium',
  // White, the paper board B04 draws as chosen (NEWLOOK-5b; it was Sepia since BOOKS B04).
  paper: 'white',
  nightByClock: false,
  nightFrom: null,
  nightUntil: null,
  readingRuler: false,
  timeLeft: 'bar',
  sidePanel: true,
};

/**
 * Shortens a database time ("22:30:00") to what a time field shows ("22:30").
 *
 * @param stored - the time as Postgres sends it, or null
 * @returns "HH:MM", or null
 */
export function shortTime(stored: string | null): string | null {
  if (stored === null) return null;
  return stored.slice(0, 5);
}

/**
 * Reads the signed-in reader's settings.
 *
 * @param client - the shared Supabase client
 * @returns the saved settings, or the defaults when the reader has saved none
 * Errors: throws with the database's message when they can't be read.
 */
export async function fetchReadingSettings(client: AppSupabaseClient): Promise<ReadingSettings> {
  const { data, error } = await client
    .from('reading_settings')
    .select(
      'font, text_size, line_spacing, line_width, paper, night_by_clock, night_from, night_until, reading_ruler, time_left, side_panel',
    )
    .maybeSingle();
  if (error !== null) throw new Error(`Could not read your reading settings: ${error.message}`);
  if (data === null) return defaultReadingSettings;
  return {
    font: data.font,
    textSize: data.text_size,
    lineSpacing: data.line_spacing,
    lineWidth: data.line_width,
    paper: data.paper,
    nightByClock: data.night_by_clock,
    nightFrom: shortTime(data.night_from),
    nightUntil: shortTime(data.night_until),
    readingRuler: data.reading_ruler,
    // Anything but 'page' reads as the default, so the bar never loses its minutes by mistake.
    timeLeft: data.time_left === 'page' ? 'page' : 'bar',
    sidePanel: data.side_panel,
  };
}

/**
 * Saves the reader's whole set of settings.
 *
 * @param client - the shared Supabase client
 * @param settings - every setting, as the panel shows them now
 * Errors: throws with the database's message when they can't be saved.
 */
export async function saveReadingSettings(
  client: AppSupabaseClient,
  settings: ReadingSettings,
): Promise<void> {
  const { error } = await client.rpc('save_reading_settings', {
    wanted_font: settings.font,
    // The generated type says number, but the function takes null for "follow the device".
    wanted_text_size: settings.textSize as number,
    wanted_line_spacing: settings.lineSpacing,
    wanted_line_width: settings.lineWidth,
    wanted_paper: settings.paper,
    wanted_night_by_clock: settings.nightByClock,
    // The generated types say string, but the function takes null for "not set yet".
    wanted_night_from: settings.nightFrom as string,
    wanted_night_until: settings.nightUntil as string,
    wanted_reading_ruler: settings.readingRuler,
    wanted_time_left: settings.timeLeft,
    wanted_side_panel: settings.sidePanel,
  });
  if (error !== null) throw new Error(`Could not save your reading settings: ${error.message}`);
}
