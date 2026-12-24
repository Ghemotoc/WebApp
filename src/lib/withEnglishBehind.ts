/**
 * Lays a language's texts over the English ones, so a text that isn't translated yet reads in
 * English, never in Romanian and never as an empty line (LANG-1: English is the site's default;
 * S1-E18-03 for the emails, S1-E18-02 for the pages' search words).
 *
 * Who calls it: server/email-texts.ts and src/lib/otherLanguageTexts.ts. What it calls: nothing.
 */

/**
 * Lays one language's texts over the English ones, group by group.
 *
 * @param own - the language's texts; any part may be missing
 * @param english - the English texts, which have every key
 * @returns every key, in the language where it has the text
 */
export function withEnglishBehind<EnglishTexts extends object>(
  own: object,
  english: EnglishTexts,
): EnglishTexts {
  const merged = { ...english, ...own } as Record<string, unknown>;
  for (const [key, englishValue] of Object.entries(english)) {
    const ownValue = (own as Record<string, unknown>)[key];
    // Only a group of texts is merged further; a single text is taken whole.
    if (typeof englishValue === 'object' && typeof ownValue === 'object' && ownValue !== null) {
      merged[key] = withEnglishBehind(ownValue, englishValue as object);
    }
  }
  // The English keys are all there, so the merged texts have the same shape.
  return merged as EnglishTexts;
}
