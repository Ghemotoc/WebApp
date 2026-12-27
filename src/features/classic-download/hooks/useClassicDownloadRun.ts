/**
 * useClassicDownloadRun: makes one file and follows where it is (story S1-E5-31).
 *
 * Who calls it: ClassicDownloadDialog. What it calls: downloadClassic.ts, loaded only when the
 * reader presses Download, and saveFile().
 */
import { useEffect, useRef, useState } from 'react';

import { saveFile } from '@/features/data-export/lib/saveFile';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { getSupabaseClient } from '@/lib/supabase';

import type { ClassicDownloadAnswer } from '../api/classicDownload';
import type { ClassicDownloadChoice, ClassicDownloadResult } from '../lib/downloadClassic';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

/** A choice that turned out to have no PDF: why, and for which chapter (null: the whole book). */
export interface NoPdfAnswer {
  reason: 'letters' | 'length';
  chapterCode: string | null;
}

/** What the dialog shows. */
export type ClassicDownloadState =
  | { phase: 'choosing'; noPdf: NoPdfAnswer | null }
  | { phase: 'working'; choice: ClassicDownloadChoice; arrived: number }
  /** stoppedAt counts the chapters from 1 in the order of the book; null for any other fault. */
  | { phase: 'failed'; choice: ClassicDownloadChoice; stoppedAt: number | null }
  | { phase: 'unavailable' }
  | { phase: 'saved'; choice: ClassicDownloadChoice; fileName: string };

const choosing: ClassicDownloadState = { phase: 'choosing', noPdf: null };

/** Saves a finished file and says what the dialog shows next. */
function stateAfter(
  answer: ClassicDownloadResult,
  choice: ClassicDownloadChoice,
): ClassicDownloadState {
  if (answer.result === 'noPdf') {
    const { reason } = answer;
    return { phase: 'choosing', noPdf: { reason, chapterCode: choice.chapterCode } };
  }
  if (answer.result === 'unavailable') return { phase: 'unavailable' };
  if (answer.result === 'failed') return { phase: 'failed', choice, stoppedAt: null };
  saveFile(answer);
  return { phase: 'saved', choice, fileName: answer.fileName };
}

/** The chapter an error names, or null for any other fault. */
function chapterOf(error: unknown): number | null {
  const isChapterStop = error instanceof Error && error.name === 'ChapterStopError';
  return isChapterStop && 'chapterNumber' in error ? Number(error.chapterNumber) : null;
}

/**
 * The run of one dialog.
 *
 * @param story - the story page's data
 * @param facts - what classic_download() said
 * @returns the state, start(choice) and stop(), which ends the work and saves nothing
 */
export function useClassicDownloadRun(story: StoryPageData, facts: ClassicDownloadAnswer) {
  const { t, i18n } = useClassicDownloadTranslation();
  const [state, setState] = useState<ClassicDownloadState>(choosing);
  const running = useRef<AbortController | null>(null);
  // Leaving the page stops the work too.
  useEffect(() => () => running.current?.abort(), []);

  /** Ends the work and shows the choices again. */
  function stop() {
    running.current?.abort();
    running.current = null;
    setState(choosing);
  }

  /** Makes the file for a choice. */
  async function start(choice: ClassicDownloadChoice) {
    running.current?.abort();
    const control = new AbortController();
    running.current = control;
    const show = (next: ClassicDownloadState) => {
      // A stopped run says nothing more: the reader may have started another one.
      if (!control.signal.aborted) setState(next);
    };
    show({ phase: 'working', choice, arrived: 0 });
    try {
      const [{ downloadClassic }, client] = await Promise.all([
        import('../lib/downloadClassic'),
        getSupabaseClient(),
      ]);
      if (client === null) throw new Error('The app is not connected to its database.');
      const answer = await downloadClassic(story, facts, choice, {
        client,
        t,
        languageCode: i18n.language,
        onChapter: (arrived) => show({ phase: 'working', choice, arrived }),
        signal: control.signal,
      });
      if (!control.signal.aborted) show(stateAfter(answer, choice));
    } catch (error) {
      show({ phase: 'failed', choice, stoppedAt: chapterOf(error) });
    }
  }

  return { state, start, stop };
}
