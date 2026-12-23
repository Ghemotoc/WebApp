/**
 * Adds the texts of the notice before a 16+ or 18+ chapter (the "adultGate" namespace: the
 * question for visitors and "log in or join free") to the translations the first time the notice
 * renders (story S1-E10-15; before it, these words sat in the reading namespace).
 *
 * Why not in the reading namespace: its texts travel in every chapter's first download, which sits
 * at its budget (scripts/check-bundle-size.ts). The notice shows only to visitors on a few works and
 * is a lazy chunk already, so its words travel with it (same pattern as
 * registerMatureGateTranslations.ts).
 * Who calls it: AdultQuestionNotice, through useAdultGateTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishAdultGate from '@/locales/en/adultGate.json';
import romanianAdultGate from '@/locales/ro/adultGate.json';

/**
 * useTranslation('adultGate'), after making sure the texts are registered.
 *
 * @returns what useTranslation('adultGate') returns: t and the i18n instance
 */
export const useAdultGateTranslation = createNamespaceTranslations(
  'adultGate',
  romanianAdultGate,
  englishAdultGate,
).useNamespaceTranslation;
