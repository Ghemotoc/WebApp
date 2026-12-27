/**
 * Adds the words of the credit under an open-license translation (the "translationCredit"
 * namespace) when that line first renders (story S1-E5-40). They stand apart from reading.json,
 * because only the website shows this line so far; the apps get it with a story of their own.
 *
 * The words are LEGAL's (27 Dec 2026): change one only with a new yes from LEGAL.
 * Who calls it: ClassicCredit, through the hook. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/translationCredit.json';
import romanianText from '@/locales/ro/translationCredit.json';

const translationCreditTranslations = createNamespaceTranslations(
  'translationCredit',
  romanianText,
  englishText,
);

/** The translation hook for the credit line: registers the texts first, then reads them. */
export const useTranslationCreditTranslation =
  translationCreditTranslations.useNamespaceTranslation;
