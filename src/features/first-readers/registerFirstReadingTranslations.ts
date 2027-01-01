/**
 * Adds the texts of the reader's side (the "firstReading" namespace: the request, the reader's page
 * and the answers in the Inbox) when one of its screens first renders (story S1-E3-24), so they
 * stay out of the first page's download and out of the writer's page.
 * Who calls it: the components of this folder. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishFirstReading from '@/locales/en/firstReading.json';
import romanianFirstReading from '@/locales/ro/firstReading.json';

const firstReadingTranslations = createNamespaceTranslations(
  'firstReading',
  romanianFirstReading,
  englishFirstReading,
);

/** useTranslation('firstReading'), after making sure the texts are registered. */
export const useFirstReadingTranslation = firstReadingTranslations.useNamespaceTranslation;
