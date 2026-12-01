/**
 * Adds the premium notices' text (the "premium" namespace) to the translations when one of this
 * folder's components first renders (story PREMIUM-1).
 *
 * Why not with the rest: the notices show only on the Atlas and Story stats, so the text travels
 * with this folder. Who calls it: every component in this folder, through usePremiumTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishPremium from '@/locales/en/premium.json';
import romanianPremium from '@/locales/ro/premium.json';

const premiumTranslations = createNamespaceTranslations('premium', romanianPremium, englishPremium);

/**
 * Registers the texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerPremiumTranslations = premiumTranslations.register;

/**
 * The translation hook for this folder: registers the texts first, then reads them.
 *
 * @returns useTranslation('premium')
 */
export const usePremiumTranslation = premiumTranslations.useNamespaceTranslation;
