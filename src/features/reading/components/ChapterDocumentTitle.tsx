/**
 * ChapterDocumentTitle: the browser tab's title while a chapter is open, "The storm · Letters by
 * Ion Creangă, translated by Ana Vlad" (FOOTER-SEO-1, part 3; Robert, 19 Dec 2026).
 *
 * Who uses it: ChapterReading and TeaserPage.
 * What it calls: useWorkCredit and chapterPageTitle(), the rule the first HTML follows too
 * (server/link-preview.ts), and chapterHeading() to name a chapter without a title ("Chapter 3").
 */
import { useTranslation } from 'react-i18next';

import { chapterHeading } from '@/lib/chapter-kinds';
import { chapterPageTitle } from '@/lib/workCredit';

import type { ReaderChapter } from '../api/chapter';
import { useWorkCredit } from '../hooks/useWorkCredit';

/**
 * Renders the title.
 *
 * @param props.chapter - the open chapter
 * @returns the title element
 */
export function ChapterDocumentTitle({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  const credit = useWorkCredit(chapter.story);
  const chapterName = chapter.title === '' ? chapterHeading(t, chapter) : chapter.title;
  return <title>{chapterPageTitle(credit, chapterName)}</title>;
}
