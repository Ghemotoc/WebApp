/**
 * A classic published as a historical document, and the one call its gate makes (story
 * HISTDOC-1, board B25; Robert, 18 Dec 2026, 07:02 to 07:07 UTC: the erotica treatment, a blurb
 * before reading starts and a note at the side of every page, worded as a waiver).
 *
 * get_story_page() and get_chapter() send `historical_document`: null for every other work, or
 * the kind, the year, the staff-written line on what the work argues for (one per interface
 * language) and the version of the acceptance wording. The gate itself is MATURE-1's
 * `mature_gate`: while it isn't null, get_chapter() sends no text.
 * GDPR art. 9 (LEGAL, 18 Dec 2026, 07:11 UTC): which works a person opens can reveal political
 * opinions, so a member's acceptance is kept once per account per wording version, covering every
 * historical document, with no work named; a visitor's is kept for the visit only
 * (src/lib/visitorHistorical.ts) and never stored.
 * Who calls it: storyPage.ts and chapter.ts (historicalDocumentOf), HistoricalGate,
 * HistoricalContextNote and HistoricalSideNote.
 * What it calls next: the confirm_historical_document() database function.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** A historical document's facts, as the gate and the notes need them. */
export interface HistoricalDocument {
  /** The kind of context note; only 'extremist_historical' today. */
  kind: string;
  /** The year the work first came out, or null when the record has none. */
  year: number | null;
  /** What the work argues for, one line per interface language ({ en, ro }). */
  views: Record<string, string>;
  /** The version of the acceptance wording the gate shows; the database refuses an older one. */
  textVersion: string;
}

/**
 * Reads the line on what each language says the work argues for, keeping only short texts.
 *
 * @param value - the `views` object as the database sent it
 * @returns the lines by language code
 */
function viewsOf(value: unknown): Record<string, string> {
  const views: Record<string, string> = {};
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return views;
  for (const [language, line] of Object.entries(value as Record<string, unknown>)) {
    if (typeof line === 'string' && line.trim() !== '') views[language] = line.trim();
  }
  return views;
}

/**
 * Reads `historical_document` from an answer, whatever was stored (older cached answers carry none).
 *
 * @param value - the field as the database sent it
 * @returns the facts, or null for an ordinary work
 */
export function historicalDocumentOf(value: unknown): HistoricalDocument | null {
  if (value === null || typeof value !== 'object') return null;
  const row = value as { kind?: unknown; year?: unknown; views?: unknown; text_version?: unknown };
  if (typeof row.kind !== 'string' || typeof row.text_version !== 'string') return null;
  return {
    kind: row.kind,
    year: typeof row.year === 'number' ? row.year : null,
    views: viewsOf(row.views),
    textVersion: row.text_version,
  };
}

/**
 * The line on what the work argues for, in the interface language (board B25: the page follows
 * the interface language), else in English, else none.
 *
 * @param document - the historical document
 * @param language - the interface language ('ro', 'en' or a region form such as 'en-GB')
 * @returns the line, or an empty text when staff haven't written one
 */
export function historicalViewLine(document: HistoricalDocument, language: string): string {
  const base = language.split('-')[0] ?? language;
  return document.views[base] ?? document.views.en ?? '';
}

/** What the member saw when they accepted: the record keeps it, with no work named. */
export interface HistoricalAcceptance {
  textVersion: string;
  /** The interface language the words were shown in. */
  locale: string;
  /** The acceptance line and the button's words exactly as shown, without the work's title. */
  shownText: string;
}

/**
 * The signed-in adult accepts the historical-document wording, once per account per version.
 *
 * @param client - the shared Supabase client
 * @param acceptance - the wording's version, the language and the words shown
 * @returns nothing once saved
 * Errors: throws with Supabase's message when signed out, under 18, where the age check comes
 *   first, when the wording changed since the page loaded, or when the database can't be reached.
 */
export async function confirmHistoricalDocument(
  client: AppSupabaseClient,
  acceptance: HistoricalAcceptance,
): Promise<void> {
  const { error } = await client.rpc('confirm_historical_document', {
    text_version: acceptance.textVersion,
    locale: acceptance.locale,
    shown_text: acceptance.shownText,
  });
  if (error !== null) throw new Error(`Could not save the acceptance: ${error.message}`);
}
