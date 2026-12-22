/**
 * useWorkCredit: a work's full credit in the interface language, for the titles of the pages where
 * someone reads (FOOTER-SEO-1, part 3; Robert, 19 Dec 2026: a page title names the work on screen,
 * its writer and, for a translation, its translator).
 *
 * Who calls it: StoryPage, ChapterReading and TeaserPage.
 * What it calls: workCredit() and creditName() (src/lib/workCredit.ts), with the reading
 * namespace's storyFooter words, the same words the server's first HTML uses.
 */
import { useTranslation } from 'react-i18next';

import { creditName, workCredit, type WorkCredit, type WorkCreditWords } from '@/lib/workCredit';

/** What the credit needs to know about a work. */
interface CreditedWork {
  title: string;
  writer: { displayName: string; handle: string };
  /** The translator, or null (missing counts as null). */
  translatorName?: string | null;
}

/**
 * Builds the credit.
 *
 * @param work - the title, the writer and the translator
 * @returns the credit, whole ("Letters by Ion Creangă, translated by Ana Vlad") and short
 */
export function useWorkCredit(work: CreditedWork): WorkCredit {
  const { t } = useTranslation('reading');
  const words = t('storyFooter', { returnObjects: true }) as WorkCreditWords;
  return workCredit(
    {
      title: work.title,
      writerName: creditName(work.writer.displayName, work.writer.handle),
      translatorName: work.translatorName ?? null,
    },
    words,
  );
}
