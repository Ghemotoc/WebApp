/**
 * Adds the texts of About this story at the end of a chapter (the "chapterEndAbout" namespace:
 * Ongoing, Completed and "Story page"; bundle WIDE-4; the next book of a series, S1-E21-06) to the translations when the block first
 * renders. The block's file is fetched only when the end of the chapter nears the screen, so its
 * text stays out of the chapter reader's first download and its script budget
 * (e2e/reader-performance.spec.ts, S1-E4-01b), as the readingSettings namespace does. The rest of
 * its words (the heading, chapters, words, "Writes …" and followers) are already in reading.json.
 * Who calls it: ChapterEndAbout and StoryEndWayOn, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishChapterEndAbout from '@/locales/en/chapterEndAbout.json';
import romanianChapterEndAbout from '@/locales/ro/chapterEndAbout.json';

const chapterEndAboutTranslations = createNamespaceTranslations(
  'chapterEndAbout',
  romanianChapterEndAbout,
  englishChapterEndAbout,
);

/**
 * useTranslation('chapterEndAbout'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the chapterEndAbout namespace
 */
export const useChapterEndAboutTranslation = chapterEndAboutTranslations.useNamespaceTranslation;
