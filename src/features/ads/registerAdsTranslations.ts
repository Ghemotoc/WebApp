/**
 * Adds the text of ads (the "ads" namespace) to the translations when a page with an ad slot
 * first renders (bundle SPONSORS, part a1; story S1-E12-01).
 *
 * Why not with the rest: only public pages with slots need it, so it travels with them. The
 * labels themselves ("Ad", "Sponsored") stay in common.json, because the /design specimens use
 * them too. Who calls it: every component in this folder, through useAdsTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';

// No text is given here: the chapter reader shows this namespace, so its text loads with the rest
// of the reader's language (firstTextNamespaces in src/lib/i18n-loading.ts; SPEED-3).
const adsTranslations = createNamespaceTranslations('ads');

/**
 * Registers the texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerAdsTranslations = adsTranslations.register;

/**
 * The translation hook for this folder: registers the texts first, then reads them.
 *
 * @returns useTranslation('ads')
 */
export const useAdsTranslation = adsTranslations.useNamespaceTranslation;
