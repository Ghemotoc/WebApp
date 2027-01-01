/**
 * Adds the import's words (the "manuscriptImport" namespace) when one of its screens first renders
 * (story S1-E3-31). The apps have no import, so the file is the website's only.
 *
 * Who calls it: this folder's components, the Chapters page and the new story form, through the
 * hook. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/manuscriptImport.json';
import romanianText from '@/locales/ro/manuscriptImport.json';

const importTranslations = createNamespaceTranslations(
  'manuscriptImport',
  romanianText,
  englishText,
);

/** The translation hook for the import: registers the texts first, then reads them. */
export const useImportTranslation = importTranslations.useNamespaceTranslation;
