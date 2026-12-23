/**
 * quotationMarks: the marks that open and close a quotation in each language (S1-E11-86).
 *
 * Romanian opens low and closes high („ ”), as the Romanian Academy's spelling rules ask; English
 * uses “ ”. A language that isn't listed gets the English marks until its own are added here.
 *
 * Who calls it: FounderStoryBlock (the About us page). What it calls: nothing.
 */

/** The two marks around a quotation. */
export interface QuotationMarks {
  opening: string;
  closing: string;
}

/** English marks, also used for a language without its own row. */
const englishMarks: QuotationMarks = { opening: '“', closing: '”' };

/** The languages whose marks differ from the English ones. */
const marksByLanguage: Partial<Record<string, QuotationMarks>> = {
  ro: { opening: '„', closing: '”' },
};

/**
 * Finds the marks of a language.
 *
 * @param language - a language code, such as "ro"
 * @returns its marks, or the English ones
 */
export function quotationMarksOf(language: string): QuotationMarks {
  return marksByLanguage[language] ?? englishMarks;
}
