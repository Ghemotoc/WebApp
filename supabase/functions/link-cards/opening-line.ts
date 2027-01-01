/**
 * A classic's opening line for its card (canvas Version 49, NEWLOOK-13b; Robert, 11 Dec 2026):
 * the first sentence of its first chapter, cut at a word under about 60 characters, as the big
 * quote on the deep plum card ("Marley was dead: to begin with."). A poem gives its first line, never
 * two lines run together (S1-E5-20, Robert, 23 Dec 2026).
 *
 * Who calls it: classicCard() and cardAltText() in drawings.ts. What it calls: fontsHold(); the
 * start of the chapter comes from link_card_story_details() (its `opening`, at most 1,200 letters
 * of the chapter's Markdown).
 */
import { fontsHold } from './drawable-signs.ts';

/** The longest quote the card draws big, the board's "under about 60 characters". */
export const OPENING_LINE_LENGTH = 60;

/** A line break the writer set, as Markdown stores it: two spaces or a backslash before it. */
const SET_LINE_BREAK = /(?: {2,}|\\)\n/;

/** A paragraph with fewer words than this is a heading ("STAVE I.", "Marley's Ghost"), not prose. */
const FEWEST_WORDS = 4;

/**
 * The Markdown marks taken out of a paragraph: headings, quotes, list marks, emphasis, pictures
 * and links (a link keeps its words).
 *
 * @param paragraph - one paragraph of the chapter's Markdown
 * @returns its plain words on one line
 */
function plainParagraph(paragraph: string): string {
  return paragraph
    .replace(/!\[[^\]]*\]\([^)]*\)/g, '')
    .replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')
    .replace(/^\s*(#{1,6}|>|[-*+]|\d+[.)])\s+/gm, '')
    .replace(/[*_~`]+/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/**
 * Cuts a sentence at a word so it fits the quote, with "…" when anything was left out.
 *
 * @param sentence - the first sentence
 * @returns the sentence, whole or cut
 */
function cutForQuote(sentence: string): string {
  if (sentence.length <= OPENING_LINE_LENGTH) return sentence;
  const cut = sentence.slice(0, OPENING_LINE_LENGTH);
  const lastSpace = cut.lastIndexOf(' ');
  const kept = lastSpace > 0 ? cut.slice(0, lastSpace) : cut;
  return `${kept.replace(/[\s,;:.–—-]+$/u, '')}…`;
}

/**
 * The opening line of a classic: the first prose paragraph's first sentence, cut to fit.
 *
 * @param chapterStart - the start of the first chapter's Markdown, or null
 * @returns the line, or null when the chapter has no prose to quote or the card's fonts can't draw it
 */
export function openingLine(chapterStart: string | null | undefined): string | null {
  if (chapterStart === null || chapterStart === undefined) return null;
  // Step 1: the first paragraph that reads as prose, skipping headings and short title lines.
  // A stanza is read line by line, so its number ("I") is skipped and its first line stands alone.
  const paragraphs = chapterStart
    .split(/\n\s*\n/)
    .flatMap((paragraph) => paragraph.split(SET_LINE_BREAK))
    .map(plainParagraph);
  const prose = paragraphs.find((paragraph) => paragraph.split(' ').length >= FEWEST_WORDS);
  if (prose === undefined) return null;
  // Step 2: its first sentence (the whole paragraph when it has no full stop yet).
  const sentence = /^.*?[.!?…](?=\s|$)/u.exec(prose)?.[0] ?? prose;
  const line = cutForQuote(sentence);
  // Step 3: a line with a sign the fonts lack isn't quoted, so no empty box shows (S1-E5-56).
  return fontsHold(line) ? line : null;
}
