/**
 * keptSketch: what a visitor typed in the home page's small editor, kept in this browser between
 * pressing "Keep it: join free" and finishing the sign-up (KEEPIT-1; Robert, 12 Dec 2026).
 *
 * Why: the sketch should be a draft in the new account. The sign-up sends it with the sign-up data
 * (`sketch`), and the database keeps it with the account from then on, so it no longer depends on
 * this browser (supabase/migrations/…_keepit_1_home_sketch_kept_at_sign_up.sql). This file only
 * bridges the few minutes before the account exists.
 * Who calls it: LandingWriteSketch (keepFormattedSketch), api/signUp.ts (readKeptSketch, forgetKeptSketch).
 * Privacy: the text stays in this browser's storage only until the sign-up sends it, or 30 days.
 */

/** The three layouts the home page's editor offers, as chapters.layout. */
export type SketchLayout = 'prose' | 'poem' | 'play';

/** A sketch as the sign-up sends it: the title, the text as chapter Markdown and the layout. */
export interface KeptSketch {
  title: string;
  body: string;
  layout: SketchLayout;
}

/** The browser storage key. */
export const KEPT_SKETCH_KEY = 'kept-sketch';

/** How long an unsent sketch waits in the browser. */
const KEEP_FOR_MILLISECONDS = 30 * 24 * 60 * 60 * 1000;

/** The longest title a chapter takes (TITLES-1) and the longest text the database keeps. */
export const SKETCH_TITLE_LIMIT = 200;
export const SKETCH_TEXT_LIMIT = 8000;
export const SKETCH_BODY_LIMIT = 10000;

/** Characters that mean something in Markdown, escaped so plain typing stays plain text. */
const markdownCharacters = /[\\`*_[\]<>#~|!]/g;

/**
 * A play's speech typed as "MARA: words": a name of at most four words and 40 characters, a colon,
 * then the line (the same reading as pastedParagraphToPlay() in the editor, playDocument.ts).
 */
export const playSpeechLine = /^([^\s:][^:]{0,39}):\s+(\S.*)$/;

/**
 * Escapes one piece of plain text so Markdown reads it as plain text. The home page's Recipe and
 * How-to boxes use it too (sketchFields.ts).
 *
 * @param text - the piece
 * @returns the escaped piece
 */
export function escapeMarkdown(text: string): string {
  return text.replace(markdownCharacters, (character) => `\\${character}`);
}

/**
 * Turns one typed line into one paragraph of chapter text.
 *
 * @param line - the line, trimmed and not empty
 * @param layout - the layout picked in the editor
 * @returns the paragraph's Markdown
 */
function lineToParagraph(line: string, layout: SketchLayout): string {
  // Step 1: in a play, "NAME: words" is stored as a speech, "**NAME:** words" (LAYOUTS-1), so the
  // chapter opens in the play editor with the name beside its line.
  const speech = layout === 'play' ? playSpeechLine.exec(line) : null;
  const name = speech?.[1]?.trim() ?? '';
  const words = speech?.[2] ?? '';
  if (name !== '' && words !== '' && name.split(/\s+/).length <= 4) {
    return `**${escapeMarkdown(name)}:** ${escapeMarkdown(words)}`;
  }
  // Step 2: formatting characters anywhere in the line.
  const escaped = escapeMarkdown(line);
  // Step 3: a list start at the beginning of a line ("- ", "+ ", "1. ").
  return escaped.replace(/^([-+])(\s)/, '\\$1$2').replace(/^(\d+)\.(\s)/, '$1\\.$2');
}

/**
 * Turns plain typing into chapter text (the Markdown subset of CLAUDE.md rule 8): every line of
 * its own becomes a paragraph (a poem's lines, as the poem editor keeps them), characters Markdown
 * would read as formatting are escaped, so "*Hello*" stays "*Hello*" and "<b>" is never taken for
 * HTML, and in a play "NAME: words" becomes a speech.
 *
 * @param text - what the visitor typed
 * @param layout - the layout picked in the editor (prose when left out)
 * @returns the chapter text, or an empty string
 */
export function plainTextToChapterMarkdown(text: string, layout: SketchLayout = 'prose'): string {
  return text
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line !== '')
    .map((line) => lineToParagraph(line, layout))
    .join('\n\n');
}

/**
 * The browser storage, or null where there is none (a private window that refuses it).
 *
 * @returns the storage or null
 */
function browserStorage(): Storage | null {
  try {
    return typeof window === 'undefined' ? null : window.localStorage;
  } catch {
    return null;
  }
}

/**
 * Keeps the sketch in this browser for the sign-up, when there is something in it.
 *
 * @param sketch - the title, the plain text and the layout from the home page's editor
 * @param storage - the storage to use (tests pass their own)
 * @returns true when a sketch was kept
 */
export function keepSketch(
  sketch: { title: string; text: string; layout: SketchLayout },
  storage: Storage | null = browserStorage(),
): boolean {
  const body = plainTextToChapterMarkdown(sketch.text.slice(0, SKETCH_TEXT_LIMIT), sketch.layout);
  return keepFormattedSketch({ title: sketch.title, body, layout: sketch.layout }, storage);
}

/**
 * Cuts chapter Markdown to the database's limit at the last paragraph that fits, so a cut never
 * leaves half a bold mark or half a link behind.
 *
 * @param body - the chapter Markdown
 * @returns the Markdown, at most SKETCH_BODY_LIMIT characters
 */
export function fitSketchBody(body: string): string {
  if (body.length <= SKETCH_BODY_LIMIT) return body;
  const cut = body.slice(0, SKETCH_BODY_LIMIT);
  const lastBreak = cut.lastIndexOf('\n\n');
  return lastBreak > 0 ? cut.slice(0, lastBreak) : cut;
}

/**
 * Keeps a sketch whose text is already chapter Markdown: the home page's editor with its
 * formatting toolbar (bold, headings, quotes, lists, scene breaks and links; Robert, 12 Dec 2026:
 * the try-it editor gets every tool on the canvas, and the kept draft keeps the formatting).
 *
 * @param sketch - the title, the chapter Markdown and the layout
 * @param storage - the storage to use (tests pass their own)
 * @returns true when a sketch was kept
 */
export function keepFormattedSketch(
  sketch: KeptSketch,
  storage: Storage | null = browserStorage(),
): boolean {
  const title = sketch.title.replace(/\s+/g, ' ').trim().slice(0, SKETCH_TITLE_LIMIT);
  const body = sketch.body.trim();
  // Step 1: nothing typed, nothing kept (and an older sketch is left alone).
  if (storage === null || (title === '' && body === '')) return false;
  // Step 2: the database keeps up to 10,000 characters, cut at a paragraph.
  const kept = { title, body: fitSketchBody(body), layout: sketch.layout };
  try {
    storage.setItem(KEPT_SKETCH_KEY, JSON.stringify({ ...kept, keptAt: Date.now() }));
    return true;
  } catch {
    // A full or refused storage: the sign-up simply goes on without the sketch.
    return false;
  }
}

/**
 * Reads a JSON value safely.
 *
 * @param raw - the stored text
 * @returns the value, or null when it isn't JSON
 */
function parseJson(raw: string): unknown {
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

/**
 * Checks that a stored value is a sketch younger than 30 days.
 *
 * @param value - what the storage held
 * @param now - the current time in milliseconds
 * @returns the sketch, or null
 */
function asFreshSketch(value: unknown, now: number): KeptSketch | null {
  if (typeof value !== 'object' || value === null) return null;
  const stored = value as Record<string, unknown>;
  const layouts: readonly string[] = ['prose', 'poem', 'play'];
  if (typeof stored.title !== 'string' || typeof stored.body !== 'string') return null;
  if (typeof stored.layout !== 'string' || !layouts.includes(stored.layout)) return null;
  if (typeof stored.keptAt !== 'number' || now - stored.keptAt > KEEP_FOR_MILLISECONDS) return null;
  return { title: stored.title, body: stored.body, layout: stored.layout as SketchLayout };
}

/**
 * The sketch waiting in this browser, if any.
 *
 * @param storage - the storage to read (tests pass their own)
 * @param now - the current time in milliseconds
 * @returns the sketch, or null when there is none or it is older than 30 days
 */
export function readKeptSketch(
  storage: Storage | null = browserStorage(),
  now: number = Date.now(),
): KeptSketch | null {
  const raw = storage?.getItem(KEPT_SKETCH_KEY) ?? null;
  return raw === null ? null : asFreshSketch(parseJson(raw), now);
}

/**
 * Forgets the sketch in this browser, once the sign-up has sent it.
 *
 * @param storage - the storage to clear (tests pass their own)
 */
export function forgetKeptSketch(storage: Storage | null = browserStorage()): void {
  try {
    storage?.removeItem(KEPT_SKETCH_KEY);
  } catch {
    // Nothing to do: an unreadable storage holds nothing we could clear.
  }
}
