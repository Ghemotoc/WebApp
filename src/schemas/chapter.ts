/**
 * The chapter draft's rules, shared by the editor and the autosave (story S1-E3-02a; CLAUDE.md
 * rule 8; ADR 0005). The database checks the same rules again in save_chapter_draft() and
 * check_chapter_text() (supabase/migrations/…_s1_e3_02a_chapters.sql).
 *
 * Who uses it: useAutosave() checks the title and body before each save; the chapter editor's
 * converters (src/features/writing/lib/chapterMarkdown.ts) have already dropped every node
 * outside the allow-list, so this is the last net: no HTML tag, no script link, not too long,
 * and ş/ţ corrected (rule 4). Pictures (S1-E3-09): each needs alt text of at most 300
 * characters, and a chapter holds at most 30 (check_chapter_pictures() in the database also
 * checks each picture is the writer's own). Music and video cards (S1-E3-10): at most 10
 * (check_chapter_embeds() also checks each card is the writer's own). Footnotes (BOOKS-D05b): each
 * note at most 600 characters (board D13, "45 of 600"; src/lib/chapter-footnotes.ts).
 */
import { z } from 'zod';

import {
  MAXIMUM_ALT_TEXT_LENGTH,
  MAXIMUM_PICTURES_PER_CHAPTER,
  pictureReferencesIn,
} from '@/lib/chapter-pictures';
import { embedReferenceCount, MAXIMUM_EMBEDS_PER_CHAPTER } from '@/lib/chapter-embeds';
import { footnotesIn, MAXIMUM_FOOTNOTE_LENGTH } from '@/lib/chapter-footnotes';
import { normaliseRomanianLetters } from '@/lib/romanian-text';

/** The chapter title's limit: 200 characters with spaces (Robert, 11 Dec 2026, TITLES-1; the database constraint matches). */
export const MAXIMUM_CHAPTER_TITLE_LENGTH = 200;

/** The body's limit in characters (the setting chapter_max_characters; proposal 100,000). */
export const MAXIMUM_CHAPTER_CHARACTERS = 100_000;

/** A "<letter", "</", "<!" or "<?": the start of an HTML tag. A bare "<" between words is fine. */
const htmlTagPattern = /<[a-zA-Z/!?]/;

/** A javascript:, data: or vbscript: address anywhere in the text. */
const scriptLinkPattern = /(javascript|data|vbscript)\s*:/i;

/**
 * The body without its backslash-escaped pairs ("\\<" is a literal "<", "\\\\" a literal backslash),
 * so a tag check sees only the characters Markdown would really read as HTML.
 *
 * @param body - the Markdown
 * @returns the body with every "\\x" pair removed
 */
function withoutEscapes(body: string): string {
  return body.replace(/\\./g, '');
}

/**
 * Whether every picture in the body has alt text (S1-E3-09 criterion 1).
 *
 * @param body - the Markdown
 * @returns false when one has none
 */
function everyPictureHasAlt(body: string): boolean {
  return pictureReferencesIn(body).every((reference) => reference.alt.trim() !== '');
}

/**
 * Whether every picture's alt text fits.
 *
 * @param body - the Markdown
 * @returns false when one is over 300 characters
 */
function everyAltFits(body: string): boolean {
  return pictureReferencesIn(body).every(
    (reference) => reference.alt.length <= MAXIMUM_ALT_TEXT_LENGTH,
  );
}

/**
 * Whether every footnote fits (BOOKS-D05b; the note box stops at 600 characters, so this only
 * catches text that arrived another way, such as a copy kept on the device).
 *
 * @param body - the Markdown
 * @returns false when one note is over 600 characters
 */
function everyFootnoteFits(body: string): boolean {
  return footnotesIn(body).every((note) => note.length <= MAXIMUM_FOOTNOTE_LENGTH);
}

/** The draft as the autosave sends it. */
export const chapterDraftSchema = z.object({
  title: z
    .string()
    .trim()
    .transform(normaliseRomanianLetters)
    .pipe(z.string().max(MAXIMUM_CHAPTER_TITLE_LENGTH, 'errors.titleTooLong')),
  body: z
    .string()
    .transform(normaliseRomanianLetters)
    .pipe(
      z
        .string()
        .max(MAXIMUM_CHAPTER_CHARACTERS, 'errors.bodyTooLong')
        .refine((body) => !htmlTagPattern.test(withoutEscapes(body)), 'errors.htmlNotAllowed')
        .refine((body) => !scriptLinkPattern.test(body), 'errors.linkNotAllowed')
        .refine(everyPictureHasAlt, 'errors.pictureNeedsAlt')
        .refine(everyAltFits, 'errors.altTooLong')
        .refine(
          (body) => pictureReferencesIn(body).length <= MAXIMUM_PICTURES_PER_CHAPTER,
          'errors.tooManyPictures',
        )
        .refine(
          (body) => embedReferenceCount(body) <= MAXIMUM_EMBEDS_PER_CHAPTER,
          'errors.tooManyEmbeds',
        )
        .refine(everyFootnoteFits, 'errors.footnoteTooLong'),
    ),
  /** The draft_version the editor loaded or last saved; a stale one is a conflict. */
  expectedVersion: z.number().int().min(1),
});

/** The checked draft. */
export type ChapterDraftInput = z.infer<typeof chapterDraftSchema>;
