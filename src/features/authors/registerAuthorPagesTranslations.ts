/**
 * Adds the text of the classic writers' pages (the "authorPages" namespace) when such a page first
 * renders (story S1-E5-17), so it stays out of every other page's first download.
 *
 * Who calls it: every component in src/features/authors/components, through
 * useAuthorPagesTranslation(). What it calls: createNamespaceTranslations. The languages besides
 * English and Romanian arrive with the rest of the language's text.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishAuthorPages from '@/locales/en/authorPages.json';
import romanianAuthorPages from '@/locales/ro/authorPages.json';

const authorPagesTranslations = createNamespaceTranslations(
  'authorPages',
  romanianAuthorPages,
  englishAuthorPages,
);

/**
 * useTranslation('authorPages'), after making sure the texts are registered.
 *
 * @returns what useTranslation('authorPages') returns: t and the i18n instance
 */
export const useAuthorPagesTranslation = authorPagesTranslations.useNamespaceTranslation;
