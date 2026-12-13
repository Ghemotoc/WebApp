/**
 * showcaseLines: turns the words staff write for a hero's product picture into the parts the
 * picture draws (bundle LANDING-CTA; boards A10d to A10g of the website new look).
 *
 * Staff write the picture's words in plain text fields, so the editor needs no new controls:
 * - showcase_lines holds one line per person, "name: words" ("bookfox: Read it on the bus.").
 * - showcase_text holds paragraphs separated by an empty line.
 * - A line or paragraph that starts with "> " is the highlighted one: the writer's own reply in a
 *   forum thread, or the paragraph a reader stopped on in the reader.
 * - showcase_meta may start with a share ("62% · the place is kept"), which the reader draws as
 *   its progress bar.
 * Who calls it: the pictures in components/showcase/. What it calls: nothing.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from './blocks';

/** The words inside one product picture, already in the visitor's language. */
export interface ShowcaseWords {
  /** Where the picture is: a chapter's name, a forum's path or a class's name. */
  label: string;
  /** The small state at the top right ("Saved · 2,140 words", "38 replies"). */
  status: string;
  /** The picture's own title (a chapter, a thread, a task). */
  title: string;
  /** The main text (story paragraphs, a quoted line, a due date). */
  text: string;
  /** One line per person, "name: words". */
  lines: string;
  /** The last line (when the chapter goes up, the reading progress, the actions). */
  meta: string;
}

/** One person's line, or one paragraph, ready to draw. */
export interface ShowcaseLine {
  /** Who wrote it; empty when the line names nobody. */
  name: string;
  words: string;
  /** True for a line that started with "> ". */
  isHighlighted: boolean;
}

/** The mark that highlights a line or paragraph. */
const highlightMark = '> ';

/**
 * Reads the picture's words from a hero block in one language.
 *
 * @param hero - the hero block
 * @param language - the visitor's language
 * @returns the six fields, each '' when staff left it empty
 */
export function showcaseWordsOf(hero: LandingBlock, language: LandingLanguage): ShowcaseWords {
  return {
    label: wordsOf(hero, language, 'showcase_label'),
    status: wordsOf(hero, language, 'showcase_status'),
    title: wordsOf(hero, language, 'showcase_title'),
    text: wordsOf(hero, language, 'showcase_text'),
    lines: wordsOf(hero, language, 'showcase_lines'),
    meta: wordsOf(hero, language, 'showcase_meta'),
  };
}

/**
 * Takes the "> " mark off a piece of text and says whether it was there.
 *
 * @param text - one line or paragraph, already trimmed
 * @returns the words without the mark, and whether it was highlighted
 */
function withoutMark(text: string): { words: string; isHighlighted: boolean } {
  if (!text.startsWith(highlightMark)) return { words: text, isHighlighted: false };
  return { words: text.slice(highlightMark.length).trim(), isHighlighted: true };
}

/**
 * Splits showcase_lines into people's lines: one per line of text, the name before the first
 * ": " and the words after it. Empty lines are skipped.
 *
 * @param text - the field as staff wrote it
 * @returns the lines, in order
 */
export function showcaseLinesOf(text: string): ShowcaseLine[] {
  const lines: ShowcaseLine[] = [];
  for (const rawLine of text.split('\n')) {
    const trimmed = rawLine.trim();
    if (trimmed === '') continue;
    // Step 1: the highlight mark, then the name before the first ": ".
    const { words, isHighlighted } = withoutMark(trimmed);
    const nameEnd = words.indexOf(': ');
    if (nameEnd <= 0) {
      lines.push({ name: '', words, isHighlighted });
      continue;
    }
    lines.push({
      name: words.slice(0, nameEnd).trim(),
      words: words.slice(nameEnd + 2).trim(),
      isHighlighted,
    });
  }
  return lines;
}

/**
 * Splits showcase_text into paragraphs at each empty line.
 *
 * @param text - the field as staff wrote it
 * @returns the paragraphs, each with no name
 */
export function showcaseParagraphsOf(text: string): ShowcaseLine[] {
  return text
    .split(/\n\s*\n/)
    .map((paragraph) => paragraph.trim())
    .filter((paragraph) => paragraph !== '')
    .map((paragraph) => ({ name: '', ...withoutMark(paragraph) }));
}

/**
 * The reading progress at the start of the reader's meta line ("62% · …"), for its bar.
 *
 * @param meta - showcase_meta
 * @returns a whole number from 0 to 100, or null when the line doesn't start with a share
 */
export function readingProgressOf(meta: string): number | null {
  const match = /^(\d{1,3})\s?%/.exec(meta.trim());
  if (match === null) return null;
  return Math.min(100, Number(match[1]));
}
