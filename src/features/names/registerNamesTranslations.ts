/**
 * Adds the text of the pages with names for characters (the "names" namespace) when such a page
 * first renders (S1-E3-28), so it stays out of every other page's first download.
 *
 * Who calls it: every component in src/features/names/components, through useNamesTranslation().
 * What it calls: createNamespaceTranslations. The languages besides English and Romanian arrive
 * with the rest of the language's text.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishNames from '@/locales/en/names.json';
import romanianNames from '@/locales/ro/names.json';

const namesTranslations = createNamespaceTranslations('names', romanianNames, englishNames);

/**
 * useTranslation('names'), after making sure the texts are registered.
 *
 * @returns what useTranslation('names') returns: t and the i18n instance
 */
export const useNamesTranslation = namesTranslations.useNamespaceTranslation;
