/**
 * The story statement: one sentence that says what a story is, built in one place for people,
 * search engines and answer engines (CALM-9s; Robert's canvas comments of 23 Nov 2026, boards
 * B01 to B06: "this helps for discoverability").
 *
 * "Read for free [Title], a [genre] [type] by [pen name or username], on [site]."; a plain
 * story with no genre reads "Read for free [Title] by [writer] on [site]." (Robert, 27 Nov 2026,
 * 22:44 UTC: more of the words people search for; it replaces "[Title] is a [genre] [type]
 * published on [site] by [writer].").
 * Then the blurb,
 * then the closing line for the page: the story page's, the reader's or a classic's
 * (statementClosingLine; FOOTER-SEO-1, the SEO thread's words of 19 Dec 2026).
 * A translated work names its translator after the writer: "by [writer], translated by
 * [translator], on [site]" (FOOTER-SEO-1, part 3; Robert, 19 Dec 2026).
 * The same words fill the footer of the story page and the reader, the page's description, its
 * Open Graph description and its JSON-LD, so every reader of the page, human or
 * machine, gets one consistent statement. The type comes from the category (Fiction is a story,
 * Poetry a poem, Non-fiction a non-fiction book (the "essay" keys; Robert, 27 Nov 2026), Plays a play;
 * FORMS-1, 27 Nov 2026); the genre is the story's first genre (STORYLABELS-1), else its first
 * recommended tag, when it has one.
 * The words live in the reading namespace's `storyFooter` keys of the locale files (CLAUDE.md
 * rule 4); the callers pass them in, in the story's own language.
 * Never a real name, an age, the rating (18+ adds only "For mature readers") or chapter text.
 * Who uses it: server/link-preview.ts (the page as search engines and link previews read it) and
 * the app's StoryFooterAbout (src/features/reading/components/StoryFooterAbout.tsx).
 * Nothing here imports with "@" paths: server code loads this file too.
 */

import { wordsInSentence } from './wordInSentence';

/** What kind of writing a story is, from its category. */
export type StoryType = 'story' | 'poem' | 'essay' | 'play';

/** The sentence's words in one language: the reading namespace's `storyFooter` keys. */
export interface StoryStatementWords {
  /** One sentence per type, without a genre: "Read for free {{title}} by {{writer}} on {{site}}.". */
  story: string;
  poem: string;
  essay: string;
  play: string;
  /** The same with a genre: "Read for free {{title}}, {{article}} {{genre}} story by …". */
  storyGenre: string;
  poemGenre: string;
  essayGenre: string;
  playGenre: string;
  /** The story page's closing line: "{{site}} is a free website to read and write stories online. …" (FOOTER-SEO-1). */
  site: string;
  /** The reader's closing line: "Read {{chapter}} of {{title}} free online on {{site}}. …"; the site line where left out. */
  siteReader?: string;
  /** A classic's closing line, on its page and in the reader: "Read {{title}} by {{writer}} …"; the site line where left out. */
  siteClassic?: string;
  /** "For mature readers", for 18+ only. */
  matureReaders: string;
  /** The work's credit in page titles: "{{title}} by {{writer}}" (src/lib/workCredit.ts). */
  credit: string;
  /** "translated by {{translator}}", after the writer's name (FOOTER-SEO-1). */
  translatedBy: string;
  /** The first step of the breadcrumb trail in structured data: "Read". */
  breadcrumbRead: string;
  /** The footer block's accessible name: "About this story". */
  label: string;
}

/** The facts the statement is made of. */
export interface StoryStatementFacts {
  title: string;
  /** The category's key, for example "poetry". */
  categorySlug: string | null;
  /** The story's genre (its first genre, else its first recommended tag), or null. */
  genre: string | null;
  /** The pen name, or the username when there is none. */
  writerName: string;
  /** The translator, when one is recorded (classics today); null or left out otherwise. */
  translatorName?: string | null;
  /** The language the genre's name is in, for its lower case. */
  languageCode: string;
  /** True for an 18+ story, which adds "For mature readers" (never the rating itself). */
  isMature: boolean;
}

/** One piece of the sentence: plain words, the title (drawn in <cite>) or the writer (a link). */
export interface StatementPiece {
  kind: 'text' | 'title' | 'writer';
  text: string;
}

/** Search engines show about this many characters of a description. */
export const DESCRIPTION_LENGTH = 155;

/**
 * The type of writing a category stands for.
 *
 * @param categorySlug - the category's key, or null
 * @returns "poem" for Poetry, "essay" for Non-fiction, "play" for Plays and "story" for Fiction or
 *   anything else
 */
export function storyTypeOf(categorySlug: string | null): StoryType {
  if (categorySlug === 'poetry') return 'poem';
  if (categorySlug === 'nonfiction_essays') return 'essay';
  if (categorySlug === 'plays') return 'play';
  return 'story';
}

/**
 * The English article for the word that follows it: "an" before a vowel, "a" otherwise.
 *
 * @param nextWord - the word after the article
 * @returns "a" or "an"
 */
function englishArticle(nextWord: string): string {
  return /^[aeiou]/i.test(nextWord) ? 'an' : 'a';
}

/**
 * Tidies the English genre and type words, so the sentence never says "a lyric poetry poem" or
 * "a short stories story" (SEO-PASS-1, 18 Dec 2026: the classics' most common genres read that
 * way in every story page's description). Each doubled pair becomes one natural noun; the article
 * before it stays right because the first word doesn't change. Two chained replacements keep
 * this small, because it ships with the chapter reader (scripts/check-bundle-size.ts). Text in
 * any other language never holds these English pairs, so it passes unchanged.
 *
 * @param sentence - the filled sentence
 * @returns the sentence with each doubled form said once
 */
export function tidyGenreTypeWords(sentence: string): string {
  return (
    sentence
      // "lyric poetry poem" → "lyric poem"; "short stories story" → "short story".
      .replace(/ (?:poetry|stories) (poem|story)\b/g, ' $1')
      // A plural genre that is itself the form: "sonnets poem" → "sonnet", "elegies poem" → "elegy".
      .replace(
        /\b(haiku|fairy tale|screenplay|monologue|audio drama|song lyric|sonnet|ode|ballad|epigram|fable|novella|play|eleg)(?:s|ies)? (?:poem|story|play)\b/g,
        (_pair, genre: string) => (genre === 'eleg' ? 'elegy' : genre),
      )
  );
}

/**
 * Splits a sentence template into pieces, so the title and the writer can be drawn on their own.
 *
 * @param template - the sentence with {{title}} and {{writer}} still in it
 * @param facts - the title and the writer's name
 * @returns the pieces in order
 */
function piecesOf(template: string, facts: StoryStatementFacts): StatementPiece[] {
  // Step 1: cut the text at each {{title}} and {{writer}}, keeping the placeholders.
  const parts = template.split(/(\{\{title\}\}|\{\{writer\}\})/);
  const pieces: StatementPiece[] = [];
  // Step 2: each placeholder becomes its own piece; the text around it stays plain.
  for (const part of parts) {
    if (part === '') continue;
    if (part === '{{title}}') pieces.push({ kind: 'title', text: facts.title });
    else if (part === '{{writer}}') pieces.push({ kind: 'writer', text: facts.writerName });
    else pieces.push({ kind: 'text', text: part });
  }
  return pieces;
}

/**
 * The statement's sentence, in pieces: "Read for free [Title], a [genre] [type] by [writer], on
 * [site]."
 *
 * @param facts - what the story is
 * @param words - the sentence's words in the story's language
 * @param siteName - the product's name (from the brand config, never written here)
 * @returns the pieces of the sentence
 */
export function statementSentence(
  facts: StoryStatementFacts,
  words: StoryStatementWords,
  siteName: string,
): StatementPiece[] {
  // Step 1: the type and, when the story has one, the genre in lower case ("mystery").
  const type = storyTypeOf(facts.categorySlug);
  const genre = facts.genre === null ? null : wordsInSentence(facts.genre, facts.languageCode);
  const template = genre === null ? words[type] : words[`${type}Genre`];
  // Step 2: the English article agrees with the word after it ("an essay", "a mystery story");
  // languages without one leave {{article}} out of their sentences.
  const article = englishArticle(genre ?? type);
  // Step 3: fill in everything but the title and the writer, then cut it into pieces.
  const filled = template
    .replaceAll('{{article}}', article)
    .replaceAll('{{genre}}', genre ?? '')
    .replaceAll('{{site}}', siteName);
  // Step 4: a genre that already names the form is said once ("a lyric poem", SEO-PASS-1).
  const pieces = piecesOf(tidyGenreTypeWords(filled), facts);
  // Step 5: a translation names its translator right after the writer (FOOTER-SEO-1).
  const translatorName = facts.translatorName ?? null;
  if (translatorName === null) return pieces;
  const translated = words.translatedBy.replace('{{translator}}', () => translatorName);
  return pieces.flatMap((piece): StatementPiece[] =>
    piece.kind === 'writer' ? [piece, { kind: 'text', text: `, ${translated}` }] : [piece],
  );
}

/**
 * The statement as plain text: the sentence, "For mature readers." for 18+, then the blurb.
 *
 * @param facts - what the story is
 * @param words - the words in the story's language
 * @param siteName - the product's name
 * @param blurb - the story's blurb, or an empty text
 * @returns the full statement in one line
 */
export function statementText(
  facts: StoryStatementFacts,
  words: StoryStatementWords,
  siteName: string,
  blurb: string,
): string {
  const parts = [
    statementSentence(facts, words, siteName)
      .map((piece) => piece.text)
      .join(''),
  ];
  if (facts.isMature) parts.push(`${words.matureReaders}.`);
  if (blurb.trim() !== '') parts.push(blurb.trim());
  return parts.join(' ');
}

/**
 * Shortens a text for a page's description: whole words, "…" when it was cut.
 *
 * @param text - the full text
 * @param limit - the most characters, the "…" included
 * @returns the text, or its first words and "…"
 */
export function shortenForDescription(text: string, limit = DESCRIPTION_LENGTH): string {
  const oneLine = text.replace(/\s+/g, ' ').trim();
  if (oneLine.length <= limit) return oneLine;
  // Cut at the last space that leaves room for the "…", so no word is split.
  const cut = oneLine.slice(0, limit - 1);
  const lastSpace = cut.lastIndexOf(' ');
  const words = lastSpace > 0 ? cut.slice(0, lastSpace) : cut;
  return `${words.replace(/[\s,.;:]+$/, '')}…`;
}

/** Where a closing line stands: a classic, a chapter in the reader, or a member's story page. */
export interface ClosingLinePlace {
  /** True for a classic (its author has no profile on the site). */
  isClassic: boolean;
  /** The chapter's heading ("Chapter 3") in the reader; null on the story page. */
  chapterName: string | null;
  /** True on the story's own page, where a classic's source and license already show. */
  isStoryPage: boolean;
}

/**
 * A closing line's first sentence. In every language a classic's line has two: what the site
 * offers, then where the source and license are named.
 *
 * @param line - the line with its {{places}} still in it, so a full stop in a title can't end it
 * @returns the first sentence, or the whole line when it has only one
 */
function firstSentence(line: string): string {
  const end = line.indexOf('. ');
  return end === -1 ? line : line.slice(0, end + 1);
}

/**
 * The footer's closing line for a story's page or the reader (FOOTER-SEO-1): a classic's line on
 * a classic, the reader's line in the reader, else the story page's line. A line the words don't
 * have falls back to the story page's line. A classic's own page leaves out "The source and
 * license are named on the book's page", because that page names them already (S1-E5-44).
 *
 * @param words - the words in the interface language
 * @param facts - the story's title and the writer's name
 * @param place - a classic or not, and the chapter in the reader
 * @param siteName - the product's name
 * @returns the line
 */
export function statementClosingLine(
  words: StoryStatementWords,
  facts: StoryStatementFacts,
  place: ClosingLinePlace,
  siteName: string,
): string {
  // Step 1: pick the line for this page.
  let line = words.site;
  if (place.isClassic && words.siteClassic !== undefined) {
    line = place.isStoryPage ? firstSentence(words.siteClassic) : words.siteClassic;
  } else if (place.chapterName !== null && words.siteReader !== undefined) line = words.siteReader;
  // Step 2: put the story's words in their places.
  return line
    .replaceAll('{{chapter}}', place.chapterName ?? '')
    .replaceAll('{{title}}', facts.title)
    .replaceAll('{{writer}}', facts.writerName)
    .replaceAll('{{site}}', siteName);
}
