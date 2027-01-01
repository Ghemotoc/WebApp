/**
 * Adds the words that only the website's Help page has (the "helpPage" namespace) when the page
 * renders (S1-E20-04). They stay out of the first page's download and out of the apps that way. The
 * words that the apps share are in the common texts, under website.help.
 * Who calls it: HelpNote, through the hook. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/helpPage.json';
import romanianText from '@/locales/ro/helpPage.json';

const helpPageTranslations = createNamespaceTranslations('helpPage', romanianText, englishText);

/**
 * useTranslation('helpPage'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the helpPage namespace
 */
export const useHelpPageTranslation = helpPageTranslations.useNamespaceTranslation;
