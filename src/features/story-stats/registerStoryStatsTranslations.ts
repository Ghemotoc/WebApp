/**
 * Adds the Story stats page's text (the "storyStats" namespace) to the translations when one of
 * this folder's components first renders (story PREMIUM-4).
 *
 * Why not with the rest: only writers open Story stats, so the text travels with this folder.
 * Who calls it: every component in this folder, through useStoryStatsTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishStoryStats from '@/locales/en/storyStats.json';
import romanianStoryStats from '@/locales/ro/storyStats.json';

const storyStatsTranslations = createNamespaceTranslations(
  'storyStats',
  romanianStoryStats,
  englishStoryStats,
);

/**
 * The translation hook for this folder: registers the texts first, then reads them.
 *
 * @returns useTranslation('storyStats')
 */
export const useStoryStatsTranslation = storyStatsTranslations.useNamespaceTranslation;
