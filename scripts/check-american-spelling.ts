/**
 * The spelling check of the English texts (story S1-E18-19; Robert, 23 Dec 2026: international
 * English with American spelling).
 *
 * Who calls it: scripts/check-i18n-keys.ts, so `npm run i18n:check` and CI fail when a British
 * spelling comes back in src/locales/en.
 * What it reads: the flattened English texts that script gives it. Keys, {{placeholders}} and
 * addresses keep their names, so they are left out.
 * To add a word: one line in britishSpellings, the pattern first, then what to write instead.
 */

/** A British spelling or word, and what the site writes instead. */
interface BritishSpelling {
  /** Matches the start of the word; `\b` at the end where longer words are fine. */
  pattern: RegExp;
  american: string;
}

/** The words we have used on the site before, and the common ones a writer may bring. */
const britishSpellings: BritishSpelling[] = [
  // Words ending in -our.
  { pattern: /\bbehaviour/iu, american: 'behavior' },
  { pattern: /\bcolour/iu, american: 'color' },
  { pattern: /\bfavour/iu, american: 'favor' },
  { pattern: /\bflavour/iu, american: 'flavor' },
  { pattern: /\bhonour/iu, american: 'honor' },
  { pattern: /\bhumour/iu, american: 'humor' },
  { pattern: /\bneighbour/iu, american: 'neighbor' },
  { pattern: /\brumour/iu, american: 'rumor' },
  // Words ending in -re and -ce.
  { pattern: /\bcentre/iu, american: 'center' },
  { pattern: /\bmetres?\b/iu, american: 'meter' },
  { pattern: /\btheatre/iu, american: 'theater' },
  { pattern: /\bdefence/iu, american: 'defense' },
  { pattern: /\blicence/iu, american: 'license' },
  // Verbs in -ise. The stems are listed, because "advise" and "surprise" are the same everywhere.
  {
    pattern:
      /\b(?:apolog|critic|custom|emphas|memor|organ|personal|real|recogn|standard|summar)is(?:e|ed|es|ing|ation|ations)\b/iu,
    american: 'the same word with -ize',
  },
  { pattern: /\banalys(?:e|ed|ing)\b/iu, american: 'analyze' },
  // Food words of the recipe chapter's allergens (added 28 Dec 2026).
  { pattern: /\bmollusc/iu, american: 'mollusk' },
  { pattern: /\bsoya\b/iu, american: 'soy' },
  { pattern: /\bsulphi/iu, american: 'sulfite' },
  // Double letters.
  { pattern: /\bcancell(?:ed|ing)\b/iu, american: 'canceled, canceling' },
  { pattern: /\blabell(?:ed|ing)\b/iu, american: 'labeled, labeling' },
  { pattern: /\btravell(?:ed|er|ers|ing)\b/iu, american: 'traveled, traveler' },
  // Single words.
  { pattern: /\bcatalogue/iu, american: 'catalog' },
  { pattern: /\bcos(?:y|ier|iest)\b/iu, american: 'cozy' },
  { pattern: /\bgrey/iu, american: 'gray' },
  { pattern: /\bjewellery/iu, american: 'jewelry' },
  { pattern: /\bjudgement/iu, american: 'judgment' },
  { pattern: /\blearnt\b/iu, american: 'learned' },
  { pattern: /\bprogrammes?\b/iu, american: 'program' },
  { pattern: /\btowards\b/iu, american: 'toward' },
  // Words from one country that a reader elsewhere may not know.
  { pattern: /\bpupil/iu, american: 'student' },
  { pattern: /\bstraight away\b/iu, american: 'right away' },
  { pattern: /\b(?:un)?tick(?:s|ed|ing)?\b/iu, american: 'select, clear or check mark' },
];

/** The parts of a text that are names, not words: {{placeholders}}, addresses and HTML tags. */
const namesInText = /\{\{.*?\}\}|https?:\/\/\S+|\]\([^)]*\)|<[^>]*>/gu;

/**
 * Finds English texts that use a British spelling.
 *
 * @param namespace - the file name without .json, such as "writing"
 * @param english - the flattened English translations
 * @returns one problem for each wrong word, saying what to write instead
 */
export function findBritishSpellings(namespace: string, english: Map<string, string>): string[] {
  const problems: string[] = [];
  for (const [key, text] of english) {
    // Step 1: only the words a reader sees.
    const words = text.replace(namesInText, ' ');
    // Step 2: every British spelling in them, each named once.
    for (const { pattern, american } of britishSpellings) {
      const found = pattern.exec(words);
      if (found === null) continue;
      problems.push(
        `${namespace}.json: "${key}" says "${found[0]}"; the site uses American spelling (${american})`,
      );
    }
  }
  return problems;
}
