/**
 * The writer dashboard's numbers (story S1-E3-07; board WriterDashboard 4.1).
 *
 * Who calls it: hooks/useWriterDashboard.ts.
 * What it calls next: writer_dashboard() (supabase/migrations/…_s1_e3_07_writer_dashboard.sql),
 * which adds up the writer's own chapters' totals and already applies the "fewer than 5" rule:
 * any count from one to four comes back as null, and the screen shows "fewer than 5". It never
 * returns a reader's ID or a list of readers (criterion 3).
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { Enums } from '@/lib/database.types';

/** The tiles' time period: all time, or the last 30 days. */
export type DashboardPeriod = 'all' | 'last_30_days';

/** A count as the writer may see it: a number, or null for "fewer than 5". */
export type ShownCount = number | null;

/** The five tiles (and shares, for later). */
export interface DashboardTotals {
  reads: ShownCount;
  /** A whole percentage; null when fewer than 5 readers kept a place. */
  readThrough: ShownCount;
  likes: ShownCount;
  /** How many chapters have at least one like ("Across 6 chapters"). */
  likedChapters: number;
  comments: ShownCount;
  followers: ShownCount;
  shares: ShownCount;
  /** Every follower, whatever the period (the chart's heading). */
  followersAllTime: ShownCount;
  /** New follows since Monday, Romania time ("+21 this week" beside the heading; CALM-7b). */
  followersThisWeek: ShownCount;
  /**
   * Different readers who opened a chapter (board D01's "Readers"). Undefined until
   * writer_dashboard() sends it (NEWLOOK-7a database part), so the tile stays out until then;
   * null is "fewer than 5".
   */
  readers?: ShownCount;
  /** Change on the 30 days before, in whole percent, per figure (board D01, "up 18%"). */
  changes: DashboardChanges;
}

/**
 * Each figure's change on the period before, in whole percent ("up 18% on the month before"); null
 * when it can't be told (all time, fewer than 5 readers either side, or not sent yet).
 */
export interface DashboardChanges {
  reads: number | null;
  readers: number | null;
  likes: number | null;
  notes: number | null;
}

/** One chapter's row in a story's table, and in "Not published yet". */
export interface DashboardChapter {
  storySlug: string;
  chapterCode: string;
  position: number;
  title: string;
  status: Enums<'chapter_status'>;
  scheduledFor: string | null;
  firstPublishedAt: string | null;
  editedAt: string | null;
  /** Set when the writer took a published chapter back (S1-E3-04). */
  unpublishedAt: string | null;
  draftSavedAt: string | null;
  wordCount: number;
  reads: ShownCount;
  readThrough: ShownCount;
  likes: ShownCount;
  comments: ShownCount;
  shares: ShownCount;
}

/** One of the "Latest on your chapters" cards. */
export interface LatestComment {
  displayName: string;
  handle: string;
  storySlug: string;
  chapterCode: string;
  chapterPosition: number;
  body: string;
  createdAt: string;
}

/** Everything the dashboard shows. */
export interface WriterDashboard {
  period: DashboardPeriod;
  totals: DashboardTotals;
  /** When the writer's first chapter went out ("Since chapter 1 on 5 September"); null before. */
  firstPublishedAt: string | null;
  chapters: DashboardChapter[];
  latestComments: LatestComment[];
}

/** A plain JSON object, for reading the function's answer field by field. */
type JsonObject = Record<string, unknown>;

/**
 * Reads a count that may be null ("fewer than 5").
 *
 * @param value - the JSON value
 * @returns the number, or null
 */
function countFrom(value: unknown): ShownCount {
  return typeof value === 'number' ? value : null;
}

/**
 * Reads a text field that may be missing.
 *
 * @param value - the JSON value
 * @returns the text, or null
 */
function textOrNull(value: unknown): string | null {
  return typeof value === 'string' ? value : null;
}

/** Turns the optional changes object into DashboardChanges; a missing value is null. */
function changesFrom(value: unknown): DashboardChanges {
  const row = (value ?? {}) as JsonObject;
  return {
    reads: countFrom(row.reads),
    readers: countFrom(row.readers),
    likes: countFrom(row.likes),
    notes: countFrom(row.notes),
  };
}

/** Turns the totals object into DashboardTotals. */
function totalsFrom(row: JsonObject): DashboardTotals {
  return {
    reads: countFrom(row.reads),
    readThrough: countFrom(row.read_through),
    likes: countFrom(row.likes),
    likedChapters: Number(row.liked_chapters ?? 0),
    comments: countFrom(row.comments),
    followers: countFrom(row.followers),
    shares: countFrom(row.shares),
    followersAllTime: countFrom(row.followers_all_time),
    followersThisWeek: countFrom(row.followers_this_week),
    // Step: the readers tile and the changes come with the NEWLOOK-7a database part; until then
    // the key is missing, which leaves readers undefined (no tile) rather than "fewer than 5".
    readers: 'readers' in row ? countFrom(row.readers) : undefined,
    changes: changesFrom(row.changes),
  };
}

/** Turns one chapter object into a DashboardChapter. */
function chapterFrom(row: JsonObject): DashboardChapter {
  return {
    storySlug: String(row.story_slug),
    chapterCode: String(row.chapter_code),
    position: Number(row.position),
    title: String(row.title ?? ''),
    status: row.status as Enums<'chapter_status'>,
    scheduledFor: textOrNull(row.scheduled_for),
    firstPublishedAt: textOrNull(row.first_published_at),
    editedAt: textOrNull(row.edited_at),
    unpublishedAt: textOrNull(row.unpublished_at),
    draftSavedAt: textOrNull(row.draft_saved_at),
    wordCount: Number(row.word_count ?? 0),
    reads: countFrom(row.reads),
    readThrough: countFrom(row.read_through),
    likes: countFrom(row.likes),
    comments: countFrom(row.comments),
    shares: countFrom(row.shares),
  };
}

/** Turns one comment object into a LatestComment. */
function commentFrom(row: JsonObject): LatestComment {
  return {
    displayName: String(row.display_name),
    handle: String(row.handle),
    storySlug: String(row.story_slug),
    chapterCode: String(row.chapter_code),
    chapterPosition: Number(row.chapter_position),
    body: String(row.body),
    createdAt: String(row.created_at),
  };
}

/**
 * Turns the function's JSON answer into a WriterDashboard.
 *
 * @param data - writer_dashboard()'s answer
 * @returns the dashboard
 */
export function dashboardFrom(data: unknown): WriterDashboard {
  const row = (data ?? {}) as JsonObject;
  const list = (value: unknown) => (Array.isArray(value) ? (value as JsonObject[]) : []);
  return {
    period: row.period === 'last_30_days' ? 'last_30_days' : 'all',
    totals: totalsFrom((row.totals ?? {}) as JsonObject),
    firstPublishedAt: textOrNull(row.first_published_at),
    chapters: list(row.chapters).map(chapterFrom),
    latestComments: list(row.latest_comments).map(commentFrom),
  };
}

/**
 * Reads the signed-in writer's dashboard.
 *
 * @param client - the shared Supabase client
 * @param period - the tiles' period
 * @returns the dashboard
 * Errors: throws with Supabase's message when the database refuses or can't be reached.
 */
export async function fetchWriterDashboard(
  client: AppSupabaseClient,
  period: DashboardPeriod,
): Promise<WriterDashboard> {
  const { data, error } = await client.rpc('writer_dashboard', { period });
  if (error !== null) throw new Error(`Could not read your numbers: ${error.message}`);
  return dashboardFrom(data);
}
