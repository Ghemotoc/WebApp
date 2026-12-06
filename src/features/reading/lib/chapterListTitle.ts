/**
 * chapterListTitle: a chapter's title as a chapter list shows it (NEWLOOK-5a, kit `.chl`), shared
 * by the story page's list (StoryChapterRow) and the reader's Contents (ChapterContentsPlace,
 * board B22), so both name a prologue or an untitled chapter alike.
 * Who uses it: StoryChapterRow, ChapterContentsPlace. What it calls: chapter-kinds for the names.
 */
import type { TFunction } from 'i18next';

import { chapterHeading } from '@/lib/chapter-kinds';

import type { StoryPageChapter } from '../api/storyPage';

/**
 * The title as the list shows it: a chapter's own title (its number has a column of its own), or
 * the kind's name for a prologue, an epilogue or another named kind ("Prologue: The fire").
 *
 * @param chapter - the chapter
 * @param t - the reading namespace's translate function
 * @returns the words of the title
 */
export function chapterListTitle(chapter: StoryPageChapter, t: TFunction<'reading'>): string {
  // Step 1: a numbered chapter shows its title alone; an empty one says "Untitled".
  if (chapter.kind === 'chapter' && chapter.kindNumber !== null) {
    return chapter.title === '' ? t('storyPage.untitledChapter') : chapter.title;
  }
  // Step 2: the other kinds are named; a title that only repeats the name isn't said twice.
  const kindName = chapterHeading(t, chapter);
  const title = chapter.title.trim();
  if (title === '' || title.toLocaleLowerCase() === kindName.toLocaleLowerCase()) return kindName;
  return t('storyPage.namedChapter', { kind: kindName, title });
}
