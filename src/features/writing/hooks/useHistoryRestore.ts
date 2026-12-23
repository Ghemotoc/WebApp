/**
 * useHistoryRestore: History's "Restore this version" (NEWLOOK-7b, board D20).
 *
 * The steps: the editor saves what is on screen first (so "Now stays as a version" holds the
 * latest words), then restore_chapter_version() keeps the draft as a version and puts the chosen
 * one's words in the draft, with its boxes in a recipe or a how-to guide (S1-E3-18). On success the editor loads them, History closes and the page says
 * the version is back; readers see it only after Publish. A conflict (the chapter changed on
 * another device), an inactive account or a version that is gone each get their own line.
 * Who calls it: ChapterEditorPage. What it calls: api/chapterHistory.ts.
 */
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  restoreChapterVersion,
  type ChapterVersionSummary,
  type RestoreResult,
} from '../api/chapterHistory';
import type { RestoreProblem } from '../components/ChapterHistoryBox';

import type { ChapterHistoryState } from './useChapterHistory';

/** What the editor shows after a restore. */
export interface RestoredChapter {
  title: string;
  body: string;
  version: number;
  wordCount: number;
  /** The boxes of a recipe or a guide; null in a written chapter. */
  layoutFields: unknown;
}

/** What the restore needs from the editor. */
export interface HistoryRestoreOptions {
  history: ChapterHistoryState;
  /** Saves what is on screen and says whether everything is saved now. */
  saveFirst: () => Promise<boolean>;
  /** The draft_version the text on screen is based on. */
  readVersion: () => number;
  /** Loads the restored title, words and boxes, with the draft's new version and word count. */
  applyRestored: (restored: RestoredChapter) => void;
  /** Called with the version once it is back in the draft. */
  onRestored: (version: ChapterVersionSummary) => void;
}

/** The problem a refused restore answer names. */
function problemOf(result: RestoreResult): RestoreProblem {
  if (result.status === 'conflict') return 'conflict';
  if (result.status === 'no_boxes') return 'noBoxes';
  if (result.status === 'not_active') return 'notActive';
  return 'notFound';
}

/**
 * The restore and its state.
 *
 * @returns restore(version), isRestoring and problem (null when nothing went wrong)
 */
export function useHistoryRestore(options: HistoryRestoreOptions) {
  const queryClient = useQueryClient();
  const [isRestoring, setRestoring] = useState(false);
  const [problem, setProblem] = useState<RestoreProblem | null>(null);

  /** Runs the steps; every failure ends in a plain line, never a thrown error. */
  async function restore(version: ChapterVersionSummary) {
    const text = options.history.chosenText;
    if (isRestoring || text === null) return;
    setRestoring(true);
    setProblem(null);
    try {
      // Step 1: the latest words are saved first, so they are kept as a version.
      if (!(await options.saveFirst())) {
        setProblem('notSaved');
        return;
      }
      // Step 2: the database keeps the draft and puts the version back.
      const result = await restoreChapterVersion(
        await requireClient(),
        version.id,
        options.readVersion(),
      );
      if (result.status !== 'saved') {
        setProblem(problemOf(result));
        return;
      }
      // Step 3: the editor shows what the draft holds now, which can differ from the version by a
      // deleted photo; History's list is read again next time.
      options.applyRestored({
        title: text.title,
        body: result.body,
        version: result.version,
        wordCount: result.wordCount,
        layoutFields: result.layoutFields,
      });
      void queryClient.invalidateQueries({ queryKey: ['chapter-versions'] });
      options.onRestored(version);
    } catch {
      setProblem('failed');
    } finally {
      setRestoring(false);
    }
  }

  return {
    restore: (version: ChapterVersionSummary) => void restore(version),
    isRestoring,
    problem,
    clearProblem: () => setProblem(null),
  };
}
