/**
 * Adds the words that only the story page shows (the "storyPage" namespace: the day a story is
 * updated, "Show 15 chapters" and the Story Atlas cards) when the page first renders (story
 * S1-E20-13). They stay out of the first page's download and the chapter reader's that way.
 * Who calls it: StoryFactsLine, StoryChapterList and StoryWorldLinks, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/storyPage.json';
import romanianText from '@/locales/ro/storyPage.json';

const storyPageTranslations = createNamespaceTranslations('storyPage', romanianText, englishText);

/**
 * useTranslation('storyPage'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the storyPage namespace
 */
export const useStoryPageTranslation = storyPageTranslations.useNamespaceTranslation;
