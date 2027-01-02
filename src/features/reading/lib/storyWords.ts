/**
 * storyWords: how many words a story's published chapters hold so far (bundle CALM-5; moved here
 * from AboutThisStory in WIDE-4, so the chapter end's About this story counts the same way), and
 * a chapter's own count in words, "2,140 words" (V85, Robert, 12 Dec 2026; boards B01, B02 and
 * B05).
 * Who calls it: ChapterEndAbout and ChapterEndLine (the end of a chapter), ChapterBar (the
 * reader's bar), StoryChapterRow (the story page's chapter rows) and StoryFactsLine (the story
 * page's numbers).
 * What it calls: nothing; the chapters come from get_story_page() through useStoryPage, whose
 * counts are the published text's (chapters.published_word_count, set on every publish).
 */
import type { TFunction } from 'i18next';

import type { StoryPageData } from '../api/storyPage';

/**
 * The words in the published chapters, or null when none says how long it is.
 *
 * @param story - the story page, or null
 * @returns the total, or null
 */
export function wordsSoFar(story: StoryPageData | null): number | null {
  if (story === null) return null;
  let total = 0;
  for (const chapter of story.chapters) {
    if (chapter.status === 'published' && chapter.wordCount !== null) total += chapter.wordCount;
  }
  return total > 0 ? total : null;
}

/**
 * A count of words as the reader reads it: "2,140 words" in English, "2.140 de cuvinte" in
 * Romanian. The plural follows the count (storyPage.words_one, _few, _other) and the number is
 * written the language's way (V85: locale number formatting).
 *
 * @param t - the reading translations
 * @param count - the words
 * @param language - the interface language
 * @returns the words
 */
export function wordCountText(t: TFunction<'reading'>, count: number, language: string): string {
  const value = new Intl.NumberFormat(language).format(count);
  return t('storyPage.words', { count, value });
}

/**
 * The open chapter's own published words, from the story page's chapter list, so the reader's
 * bar needs no extra request (V85; board B04's "Chapter 15 of 15 · 2,480 words · 12 min").
 *
 * @param story - the story page, or null while it loads
 * @param chapterCode - the open chapter's code
 * @returns the count, or null while the list loads or when the chapter has none
 */
export function chapterWordCount(story: StoryPageData | null, chapterCode: string): number | null {
  if (story === null) return null;
  const row = story.chapters.find((chapter) => chapter.code === chapterCode);
  if (row === undefined || row.wordCount === null || row.wordCount <= 0) return null;
  return row.wordCount;
}
