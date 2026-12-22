/**
 * The full credit of a work and the page titles built on it (bundle FOOTER-SEO-1, part 3).
 *
 * Why it exists: a page title names the work on screen, never just the product (Robert, 19 Dec
 * 2026). Wherever someone reads, that is the work's title, who wrote it and, for a translation,
 * who translated it: "Letters by Ion Creangă, translated by Ana Vlad". The server writes it into
 * the first HTML and the browser keeps the same title once the app starts, so a search result and
 * the browser tab agree.
 * Who calls it: server/link-preview.ts (pageTitle), and in the app the story page, the chapter
 * reader and the shared chapter (src/features/reading/hooks/useWorkCredit.ts).
 * What it calls: firstTitleThatFits (src/lib/searchTitle.ts) for the 60-character rule.
 * Nothing here imports with "@" paths or reads a locale file: server code loads this file too, and
 * the chapter reader downloads it, so it stays small.
 */
import { firstTitleThatFits } from './searchTitle';

/** The credit's words in one language: two of the reading namespace's `storyFooter` keys. */
export interface WorkCreditWords {
  /** "{{title}} by {{writer}}". */
  credit: string;
  /** "translated by {{translator}}". */
  translatedBy: string;
}

/** Who made a work. */
export interface WorkCreditFacts {
  title: string;
  /** The writer as readers see them: creditName(). */
  writerName: string;
  /** The translator, when one is recorded (classics today); null otherwise. */
  translatorName: string | null;
}

/** A work's credit, whole and short. */
export interface WorkCredit {
  /** "Letters by Ion Creangă, translated by Ana Vlad"; the same as `short` without a translator. */
  full: string;
  /** "Letters by Ion Creangă". */
  short: string;
}

/**
 * A writer's name in a credit: the pen name, else "@username" (never a real name; Robert, 11 Dec
 * 2026). The database sends the bare username when there is no pen name.
 *
 * @param displayName - the name the database gave
 * @param handle - the username, or null for a classic's author, who has no account
 * @returns the name to show
 */
export function creditName(displayName: string, handle: string | null): string {
  return displayName === handle ? `@${displayName}` : displayName;
}

/**
 * Builds a work's credit.
 *
 * @param facts - the title, the writer and the translator
 * @param words - the credit's words in the page's language
 * @returns the credit, whole and without the translator
 */
export function workCredit(facts: WorkCreditFacts, words: WorkCreditWords): WorkCredit {
  // Replacements are functions, so a "$" in a title stays as the writer typed it.
  const short = words.credit.replace(/\{\{(title|writer)\}\}/g, (_match, name: string) =>
    name === 'title' ? facts.title : facts.writerName,
  );
  const { translatorName } = facts;
  if (translatorName === null) return { full: short, short };
  const translated = words.translatedBy.replace('{{translator}}', () => translatorName);
  return { full: `${short}, ${translated}`, short };
}

/**
 * A story page's title: "Letters by Ion Creangă, translated by Ana Vlad · SiteName". Past 60
 * characters the site's name goes first, then the translator; the title and the writer always stay.
 *
 * @param credit - the work's credit
 * @param siteName - the product's name
 * @returns the title
 */
export function storyPageTitle(credit: WorkCredit, siteName: string): string {
  return firstTitleThatFits([`${credit.full} · ${siteName}`, credit.full, credit.short]);
}

/**
 * A chapter's title in the reader: "The storm · Letters by Ion Creangă, translated by Ana Vlad".
 * Past 60 characters the translator goes; the chapter, the title and the writer always stay.
 *
 * @param credit - the work's credit
 * @param chapterName - the chapter's title, or "Chapter 3" for one without
 * @returns the title
 */
export function chapterPageTitle(credit: WorkCredit, chapterName: string): string {
  return firstTitleThatFits([
    `${chapterName} · ${credit.full}`,
    `${chapterName} · ${credit.short}`,
  ]);
}
