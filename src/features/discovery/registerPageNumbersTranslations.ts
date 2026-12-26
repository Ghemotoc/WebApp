/**
 * Adds the words of a story list's page numbers (the "pageNumbers" namespace) when a list first
 * renders (S1-E5-35), so they stay out of the first download. A file of their own, because the apps
 * share the discovery texts and have no page numbers.
 *
 * Who calls it: components/PageNumbers.tsx. What it calls: createNamespaceTranslations. The
 * languages besides English and Romanian arrive with the rest of the language's text.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishPageNumbers from '@/locales/en/pageNumbers.json';
import romanianPageNumbers from '@/locales/ro/pageNumbers.json';

const pageNumbersTranslations = createNamespaceTranslations(
  'pageNumbers',
  romanianPageNumbers,
  englishPageNumbers,
);

/**
 * useTranslation('pageNumbers'), after making sure the texts are registered.
 *
 * @returns what useTranslation('pageNumbers') returns: t and the i18n instance
 */
export const usePageNumbersTranslation = pageNumbersTranslations.useNamespaceTranslation;
