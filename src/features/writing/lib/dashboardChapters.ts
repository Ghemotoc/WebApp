/**
 * Which state a dashboard chapter is in, and which chapters are still waiting (story S1-E3-07).
 *
 * Who calls it: ChapterStatsTable (the state words), NotPublishedYet (the waiting list),
 * YourWritingHeader ("Continue chapter 4") and WriterStoryRow (the reads and the draft named on a
 * closed row, NEWLOOK-7a). What it calls: nothing; it reads writer_dashboard()'s rows.
 */
import type { DashboardChapter } from '../api/dashboard';

/** A chapter's state as the board's pill shows it. */
export type DashboardChapterState = 'published' | 'draft' | 'scheduled' | 'unpublished';

/**
 * A chapter's state: a draft that was published once is "unpublished" (S1-E3-04).
 *
 * @param chapter - the chapter's row
 * @returns its state
 */
export function dashboardChapterState(chapter: DashboardChapter): DashboardChapterState {
  if (chapter.status === 'draft' && chapter.unpublishedAt !== null) return 'unpublished';
  return chapter.status;
}

/** How many waiting chapters the card lists. */
const mostShown = 4;

/**
 * The chapters still waiting, the most recently touched first: drafts (never published) and
 * scheduled ones. An unpublished chapter has its own place in Manage chapters.
 *
 * @param chapters - every chapter of every story
 * @returns at most four
 */
export function waitingChapters(chapters: DashboardChapter[]): DashboardChapter[] {
  const waiting = chapters.filter((chapter) => {
    const state = dashboardChapterState(chapter);
    return state === 'draft' || state === 'scheduled';
  });
  const touched = (chapter: DashboardChapter) => chapter.scheduledFor ?? chapter.draftSavedAt ?? '';
  return [...waiting]
    .sort((first, second) => touched(second).localeCompare(touched(first)))
    .slice(0, mostShown);
}

/**
 * A story's reads, all time, for its meta line in "Story by story" ("153 reads", board D01): the
 * sum of its published chapters' shown counts. A chapter at "fewer than 5" (null) adds nothing, so
 * the total never gives a hidden number away.
 *
 * @param chapters - the story's own chapters
 * @returns the total, or null when no chapter has a count to show
 */
export function storyReadsTotal(chapters: DashboardChapter[]): number | null {
  let total: number | null = null;
  for (const chapter of chapters) {
    // Only a published chapter with a shown count adds to the total.
    if (chapter.status !== 'published' || chapter.reads === null) continue;
    total = (total ?? 0) + chapter.reads;
  }
  return total;
}

/**
 * The draft a story's closed row names ("chapter 8 in draft", board D01): its most recently saved
 * draft, a chapter taken back from readers included.
 *
 * @param chapters - the story's own chapters
 * @returns the draft, or undefined when nothing is in draft
 */
export function latestDraftOf(chapters: DashboardChapter[]): DashboardChapter | undefined {
  return waitingChapters(chapters).find((chapter) => chapter.status === 'draft');
}
