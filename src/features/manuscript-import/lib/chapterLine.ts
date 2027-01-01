/**
 * Recognises a line that starts a chapter, in ten languages (story S1-E3-31).
 *
 * "Chapter 7", "CAPITOLUL VII: Chioșcul", "Kap. 3", "2. Kapitel" and "Epilogue" start one. A sentence
 * that only begins with the word, such as "Chapter one was the hardest.", does not. The words come
 * from Robin's lists (chapterWords.json, 31 Dec 2026 and 1 Jan 2027).
 * Who calls it: findChapters.ts and the import page, for the word it shows. What it calls: nothing.
 */
import chapterWordLists from './chapterWords.json';

/** One language's words. */
interface ChapterWords {
  /** The word the page shows: "Chapter". */
  shownAs: string;
  words: string[];
  /** "Ch." and the like, which count only before a number. */
  shortForms: string[];
  /** True where people write "2. Kapitel". */
  numberComesFirst: boolean;
  openingAndEnding: string[];
  /** One to thirty in words, the longest first ("twenty-one" before "twenty"). */
  numbers: string[];
}

/** What a line says about the chapter it starts. */
export interface ChapterLine {
  /** The chapter's own title, or '' when the line holds only the word and a number. */
  title: string;
}

/** The longest line that can be a chapter's heading. */
const LONGEST_LINE = 200;

/** The most words after "Chapter" in a line without a number. */
const MOST_TITLE_WORDS = 6;

/** Signs between a number and a title. */
const SIGN = /^\s*[:.)\-–—]\s*/;

/** A number: 7 or VII, and then the line's end, a space or a sign. */
const NUMBER = /^(\d{1,4}|[IVXLCDM]{1,8})(?=$|[\s:.,)\-–—])/;

/** The end of a sentence. */
const SENTENCE_END = /[.!?…,;]["”’»]?$/;

/**
 * The words for a story's language; other languages than our ten take the English ones.
 *
 * @param languageCode - the story's language ("ro", "nno")
 */
export function chapterWordsFor(languageCode: string): ChapterWords {
  const lists: Record<string, ChapterWords> = chapterWordLists;
  const isNorwegian = ['no', 'nn', 'nob', 'nno', 'nor'].includes(languageCode);
  return lists[isNorwegian ? 'nb' : languageCode] ?? chapterWordLists.en;
}

/** Small letters without accents, one sign for each sign, so places in the text stay right. */
function fold(text: string): string {
  return Array.from(text, (letter) => letter.normalize('NFD').toLowerCase().charAt(0)).join('');
}

/** What follows a word at the start of a line, or null when the line starts with something else. */
function afterWord(line: string, word: string): string | null {
  const isStart = fold(line).startsWith(fold(word));
  const next = line.charAt(word.length);
  return isStart && !/[\p{L}\p{N}]/u.test(next) ? line.slice(word.length).trim() : null;
}

/** The title behind a number, or null when the line is a sentence. */
function titleAfterNumber(tail: string, isHeading: boolean): ChapterLine | null {
  if (tail.trim() === '') return { title: '' };
  if (SIGN.test(tail)) return { title: tail.replace(SIGN, '').trim() };
  const title = tail.trim();
  const isSentence = /^\p{Ll}/u.test(title) || SENTENCE_END.test(title);
  return isSentence && !isHeading ? null : { title };
}

/** Reads the number after the word, in figures or in words; undefined when there is none. */
function readNumber(rest: string, numbers: string[], isHeading: boolean) {
  const figure = NUMBER.exec(rest)?.[0];
  // In Italian "I" is also "the": "Capitolo I ragazzi" has no number.
  const isArticle = figure === 'I' && /^I\s+\p{Ll}/u.test(rest);
  if (figure !== undefined && !isArticle) {
    return titleAfterNumber(rest.slice(figure.length), isHeading);
  }
  // A number in words counts only before the line's end or a sign: "um" and "ein" also mean "a".
  const word = numbers.find((number) => {
    const tail = afterWord(rest, number);
    return tail !== null && (tail === '' || SIGN.test(tail));
  });
  return word === undefined
    ? undefined
    : titleAfterNumber(rest.slice(word.length).trim(), isHeading);
}

/** Reads what follows a full word for chapter. */
function readAfterWord(line: string, rest: string, numbers: string[], isHeading: boolean) {
  if (rest === '') return { title: '' };
  const numbered = readNumber(rest, numbers, isHeading);
  if (numbered !== undefined) return numbered;
  if (isHeading) return { title: line };
  // Without a number, only a short line that looks like a title: "Kapitel Liebe".
  const isTitle =
    /^\p{Lu}/u.test(rest) && !SENTENCE_END.test(rest) && rest.split(' ').length <= MOST_TITLE_WORDS;
  return isTitle ? { title: rest } : null;
}

/** Reads "2. Kapitel" and "3e chapitre"; null for any other line. */
function readNumberFirst(line: string, words: ChapterWords, isHeading: boolean) {
  const number = /^\d{1,3}(?:\.|e|er|ème)?\s+/.exec(line)?.[0];
  if (!words.numberComesFirst || number === undefined) return null;
  for (const word of words.words) {
    const rest = afterWord(line.slice(number.length), word);
    if (rest !== null) return titleAfterNumber(rest, isHeading);
  }
  return null;
}

/** Reads "Prologue" and "Epilogue: The thaw"; the word stays in the title. */
function readOpeningOrEnding(line: string, words: ChapterWords): ChapterLine | null {
  const isOne = words.openingAndEnding.some((word) => {
    const rest = afterWord(line, word);
    return rest !== null && (rest === '' || SIGN.test(rest));
  });
  return isOne ? { title: line } : null;
}

/**
 * Reads one line of the manuscript.
 *
 * @param text - the line
 * @param words - the words of the story's language, from chapterWordsFor()
 * @param isHeading - true when the file marks it as a heading, so it can't be a sentence
 * @returns the chapter it starts, or null when it starts none
 */
export function readChapterLine(
  text: string,
  words: ChapterWords,
  isHeading: boolean,
): ChapterLine | null {
  const line = text.normalize('NFC').replace(/\s+/g, ' ').trim();
  if (line === '' || line.length > LONGEST_LINE) return null;
  for (const word of words.words) {
    const rest = afterWord(line, word);
    if (rest !== null) return readAfterWord(line, rest, words.numbers, isHeading);
  }
  for (const shortForm of words.shortForms) {
    const rest = afterWord(line, shortForm) ?? '';
    if (NUMBER.test(rest)) return readNumber(rest, [], isHeading) ?? null;
  }
  return readNumberFirst(line, words, isHeading) ?? readOpeningOrEnding(line, words);
}
