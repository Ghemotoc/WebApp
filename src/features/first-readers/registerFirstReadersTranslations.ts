/**
 * Adds the First readers texts (the "firstReaders" namespace) when one of its screens first renders
 * (story S1-E3-24), so they stay out of the first page's download.
 * Who calls it: the components of this folder. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishFirstReaders from '@/locales/en/firstReaders.json';
import romanianFirstReaders from '@/locales/ro/firstReaders.json';

const firstReadersTranslations = createNamespaceTranslations(
  'firstReaders',
  romanianFirstReaders,
  englishFirstReaders,
);

/** useTranslation('firstReaders'), after making sure the texts are registered. */
export const useFirstReadersTranslation = firstReadersTranslations.useNamespaceTranslation;
