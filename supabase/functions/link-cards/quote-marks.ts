/**
 * Curly quotation marks and apostrophes for the link pictures of the website's pages (S1-E18-65; Sasha,
 * 2 January 2027). Some texts in the staff editor are typed with the straight marks of a keyboard, which
 * look wrong in a big title. Marks that are curly already stay as they are.
 *
 * Who calls it: website-drawings.ts. What it calls: nothing.
 */
import type { CardLanguage } from './cards.ts';

/** A language's marks: the pair around spoken words, then the pair inside another quotation. */
interface QuoteMarks {
  outer: readonly [open: string, close: string];
  inner: readonly [open: string, close: string];
}

const ENGLISH_INNER = ['‘', '’'] as const;

/** Each language's own marks, as the texts in src/locales/ write them. French keeps a space inside. */
const marksByLanguage: Record<CardLanguage, QuoteMarks> = {
  en: { outer: ['“', '”'], inner: ENGLISH_INNER },
  ro: { outer: ['„', '”'], inner: ['«', '»'] },
  sv: { outer: ['”', '”'], inner: ['’', '’'] },
  nb: { outer: ['«', '»'], inner: ENGLISH_INNER },
  da: { outer: ['»', '«'], inner: ['›', '‹'] },
  de: { outer: ['„', '“'], inner: ['‚', '‘'] },
  fr: { outer: ['«\u00A0', '\u00A0»'], inner: ['“', '”'] },
  es: { outer: ['“', '”'], inner: ENGLISH_INNER },
  it: { outer: ['“', '”'], inner: ENGLISH_INNER },
  pt: { outer: ['“', '”'], inner: ENGLISH_INNER },
};

/** A word in single marks: 'word' or 'two words', with nothing but a space or a bracket before it. */
const SINGLE_QUOTED = /(^|[\s([“„«»"])'(?=\S)([^']*[^'\s])'(?![\p{L}\p{N}])/gu;
/** The same for double marks. */
const DOUBLE_QUOTED = /"([^"]*)"/gu;

/**
 * A text with curly marks.
 *
 * @param text - the text as staff typed it
 * @param language - its language, which decides the marks
 * @returns the text; a double mark without a partner stays as it is, because nobody can say what it means
 */
export function withCurlyMarks(text: string, language: CardLanguage): string {
  const { outer, inner } = marksByLanguage[language];
  return (
    text
      // Step 1: words in single marks, before the apostrophes, which look the same on a keyboard.
      .replace(SINGLE_QUOTED, (_all, before: string, words: string) => `${before}${inner[0]}${words}${inner[1]}`)
      // Step 2: words in double marks.
      .replace(DOUBLE_QUOTED, (_all, words: string) => `${outer[0]}${words}${outer[1]}`)
      // Step 3: what is left is an apostrophe ("don't", "writers' rights", "'90s").
      .replaceAll("'", '’')
  );
}

/**
 * The same for every text inside a value, such as a piece with its lines.
 *
 * @param value - a text, or a list or an object that holds texts
 * @param language - the language of the texts
 * @returns a copy with curly marks
 */
export function withCurlyMarksInside<Value>(value: Value, language: CardLanguage): Value {
  if (typeof value === 'string') return withCurlyMarks(value, language) as Value;
  if (Array.isArray(value)) return value.map((part: unknown) => withCurlyMarksInside(part, language)) as Value;
  if (typeof value !== 'object' || value === null) return value;
  const parts = Object.entries(value).map(([key, part]) => [key, withCurlyMarksInside<unknown>(part, language)]);
  return Object.fromEntries(parts) as Value;
}
