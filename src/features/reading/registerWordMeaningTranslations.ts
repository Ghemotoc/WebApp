/**
 * Adds the texts of the word card (the "wordMeaning" namespace) to the translations the first
 * time the card renders (story S1-E4-18a). They travel with the card, not in the reading
 * namespace, which sits in every chapter's first download at its budget.
 * Who calls it: WordMeaningCard, through useWordMeaningTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishWordMeaning from '@/locales/en/wordMeaning.json';
import romanianWordMeaning from '@/locales/ro/wordMeaning.json';

/**
 * useTranslation('wordMeaning'), after making sure the texts are registered.
 *
 * @returns what useTranslation('wordMeaning') returns: t and the i18n instance
 */
export const useWordMeaningTranslation = createNamespaceTranslations(
  'wordMeaning',
  romanianWordMeaning,
  englishWordMeaning,
).useNamespaceTranslation;
