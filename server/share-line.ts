/**
 * The one line a chat app shows under a shared story's card (og:description and
 * twitter:description), in canvas Version 48 (NEWLOOK-13b; Robert, 11 Dec 2026, via DESIGN):
 * at most 140 characters, first what the link is, then what to do. Search engines keep the
 * story statement in <meta name="description"> (CALM-9s, FOOTER-READ): only the card's line
 * changes.
 *
 * - a story: the start of its blurb, then "Mystery by inkwolf. Read free on {site}.";
 * - an 18+ story: "... Romance for mature readers by ilinca.r. Read it on {site}.";
 * - a chapter: "Chapter 15 of The Salt Mine Choir, by inkwolf. Read it free on {site}.";
 * - a classic: "A Christmas Carol by Charles Dickens. Read the whole classic free on {site}.";
 * - a shared passage keeps its quoted words (S1-E4-11), as before.
 * Who calls it: headTagsFor() in server/link-preview.ts.
 * What it calls: shortenForDescription() from src/lib/story-statement.ts; the words come from the
 * reading namespace's linkPreview keys, picked by the caller in the story's language.
 */
import { shortenForDescription } from '../src/lib/story-statement.ts';

/** The most characters in the line, the board's limit for every kind of card. */
export const SHARE_LINE_LENGTH = 140;

/** A blurb shorter than this, after cutting, says too little: the line leaves it out. */
const SHORTEST_BLURB = 24;

/** The linkPreview words the line is made of, in the story's language. */
export interface ShareLineWords {
  shareStory: string;
  shareStoryMature: string;
  shareChapter: string;
  shareClassic: string;
  storyWord: string;
}

/** What the line needs to know about the story. */
export interface ShareLineFacts {
  title: string;
  chapterTitle: string | null;
  writerName: string | null;
  /** The genre, or the category's name when there is none, or null. */
  genre: string | null;
  blurb: string | null;
  isMature: boolean;
  /** A classic's author has no username on the site. */
  isClassic: boolean;
  isChapter: boolean;
}

/**
 * Fills a text's {{name}} places.
 *
 * @param text - the text with {{name}} places
 * @param values - the value for each name
 * @returns the filled text
 */
function fill(text: string, values: Record<string, string>): string {
  return text.replace(/\{\{(\w+)\}\}/g, (place, name: string) => values[name] ?? place);
}

/**
 * The genre as the start of a sentence: "Mystery", "Ficțiune".
 *
 * @param genre - the genre or category name, or null
 * @param words - the words in the story's language
 * @returns the name with a capital first letter
 */
function sentenceGenre(genre: string | null, words: ShareLineWords): string {
  const name = genre === null || genre.trim() === '' ? words.storyWord : genre.trim();
  return name.charAt(0).toLocaleUpperCase() + name.slice(1);
}

/**
 * The blurb's start, cut so the whole line stays within the limit: its first sentence when that
 * fits, otherwise its first words and "…". Empty when too little room is left.
 *
 * @param blurb - the story's blurb, or null
 * @param room - the characters left for it, the space after it included
 * @returns the blurb's start ending in a stop or "…", or an empty text
 */
function blurbStart(blurb: string | null, room: number): string {
  if (blurb === null || blurb.trim() === '' || room - 1 < SHORTEST_BLURB) return '';
  const oneLine = blurb.replace(/\s+/g, ' ').trim();
  // The first sentence, when it ends inside the room; otherwise as many words as fit.
  const firstSentence = /^.*?[.!?…](?=\s|$)/.exec(oneLine)?.[0] ?? oneLine;
  const start = shortenForDescription(firstSentence, room - 1);
  return /[.!?…]$/.test(start) ? start : `${start}.`;
}

/**
 * The card's line for a shared story, chapter or classic.
 *
 * @param facts - the story
 * @param words - the words in the story's language
 * @param siteName - the product's name
 * @returns the line, at most SHARE_LINE_LENGTH characters
 */
export function shareLine(facts: ShareLineFacts, words: ShareLineWords, siteName: string): string {
  const values = {
    title: facts.title,
    chapter: facts.chapterTitle ?? '',
    name: facts.writerName ?? '',
    genre: sentenceGenre(facts.genre, words),
    site: siteName,
  };
  // Step 1: a chapter and a classic say what they are without the blurb.
  if (facts.isChapter && facts.chapterTitle !== null) {
    return shortenForDescription(fill(words.shareChapter, values), SHARE_LINE_LENGTH);
  }
  if (facts.isClassic) {
    return shortenForDescription(fill(words.shareClassic, values), SHARE_LINE_LENGTH);
  }
  // Step 2: a story's tail says what it is and what to do; the blurb's start fills the rest.
  const tail = fill(facts.isMature ? words.shareStoryMature : words.shareStory, values);
  const start = blurbStart(facts.blurb, SHARE_LINE_LENGTH - tail.length);
  return shortenForDescription(start === '' ? tail : `${start} ${tail}`, SHARE_LINE_LENGTH);
}
