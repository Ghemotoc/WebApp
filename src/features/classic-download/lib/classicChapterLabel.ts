/**
 * A chapter's words in the Download dialog's drop-down: "Chapter 3: The storm" (story S1-E5-31).
 *
 * Who calls it: ClassicDownloadChoices. What it calls: chapter-kinds for the names.
 */
import type { TFunction } from 'i18next';

import type { StoryPageChapter } from '@/features/reading/api/storyPage';
import { chapterHeading, type ChapterUnit } from '@/lib/chapter-kinds';

/**
 * Names one chapter.
 *
 * @param chapter - the chapter
 * @param unit - "poem" in a book of poems, else "chapter"
 * @param t - the reading namespace's translate function
 * @returns the name with the title, or one of them when the other adds nothing
 */
export function classicChapterLabel(
  chapter: StoryPageChapter,
  unit: ChapterUnit,
  t: TFunction<'reading'>,
): string {
  const kind = chapterHeading(t, chapter, unit);
  const title = chapter.title.trim();
  // A title that only repeats the name isn't said twice.
  if (title === '' || title.toLocaleLowerCase() === kind.toLocaleLowerCase()) return kind;
  return t('storyPage.namedChapter', { kind, title });
}
