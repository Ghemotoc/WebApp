/**
 * Saves the reviewed chapters as drafts, one after another (story S1-E3-31, board D27).
 *
 * When one fails, the saving stops and what is saved stays saved. A second try goes on with the
 * rest; a chapter that arrived although its answer got lost isn't made twice, because its ID was
 * made in the browser (import_chapter()).
 * Who calls it: useManuscriptImport. What it calls: api/importChapter.ts.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useEffect, useRef, useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { storyChaptersKey } from '@/features/writing/hooks/useManageChapters';
import { myStoriesKey } from '@/features/writing/hooks/useMyStories';

import { importChapter, type ImportOutcome } from '../api/importChapter';
import type { ReviewChapter } from '../lib/reviewChapters';

/**
 * Why the saving stopped: the account may only read, the database refused one chapter (S1-E3-39),
 * or anything else.
 */
export type SaveProblem =
  { why: 'notActive' } | { why: 'refused'; chapterId: string } | { why: 'stopped' };

/** Turns the answer for a chapter that wasn't saved into the reason the page shows. */
function problemOf(outcome: ImportOutcome | null, chapterId: string): SaveProblem {
  if (outcome === 'not_active') return { why: 'notActive' };
  if (outcome === 'refused') return { why: 'refused', chapterId };
  return { why: 'stopped' };
}

/** Saves one chapter; a lost connection counts as not saved. */
async function saveOne(storySlug: string, chapter: ReviewChapter): Promise<ImportOutcome | null> {
  try {
    return await importChapter(await requireClient(), storySlug, chapter);
  } catch (error) {
    // The message says what the database refused, never the writer's text.
    console.warn('An imported chapter was not saved.', error);
    return null;
  }
}

/**
 * Keeps what is saved and what is left.
 *
 * @param storySlug - the story's address
 * @param onDone - called with the number of chapters once all are saved
 * @returns the saved chapters' IDs, isSaving, the problem (or null) and save(chapters)
 */
export function useSaveChapters(storySlug: string, onDone: (count: number) => void) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const [savedIds, setSavedIds] = useState<ReadonlySet<string>>(new Set());
  const [isSaving, setIsSaving] = useState(false);
  const [problem, setProblem] = useState<SaveProblem | null>(null);
  // A writer who leaves the page stops the saving after the chapter that is on its way.
  const hasLeft = useRef(false);
  useEffect(() => {
    hasLeft.current = false;
    return () => {
      hasLeft.current = true;
    };
  }, []);

  /** Sends the chapters that aren't saved yet, in order. */
  async function save(chapters: ReviewChapter[]) {
    setProblem(null);
    setIsSaving(true);
    const saved = new Set(savedIds);
    let stoppedBy: SaveProblem | null = null;
    for (const chapter of chapters.filter(({ id }) => !savedIds.has(id))) {
      if (hasLeft.current) break;
      const outcome = await saveOne(storySlug, chapter);
      if (outcome !== 'ok') {
        stoppedBy = problemOf(outcome, chapter.id);
        break;
      }
      saved.add(chapter.id);
      setSavedIds(new Set(saved));
    }
    // The story's chapters and its numbers on Writing are read again, also after half a save.
    await queryClient.invalidateQueries({ queryKey: storyChaptersKey(userId, storySlug) });
    await queryClient.invalidateQueries({ queryKey: myStoriesKey(userId) });
    if (hasLeft.current) return;
    setIsSaving(false);
    if (stoppedBy === null) onDone(saved.size);
    else setProblem(stoppedBy);
  }

  return { savedIds, isSaving, problem, save: (chapters: ReviewChapter[]) => void save(chapters) };
}
