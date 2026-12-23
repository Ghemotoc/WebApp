/**
 * useConflictChoices: the two choices after a chapter changed on another device (S1-E3-02b), and
 * the promise that the version the writer doesn't pick stays in History (S1-E3-16).
 *
 * The steps of a pick: first the version that loses goes in History
 * (keep_unpicked_chapter_version()), then the pick is applied. When History can't keep it, nothing
 * is applied: both texts stay where they are and hasKeepFailed makes the screen say so.
 * Who calls it: ChapterEditorPage (the buttons above the paper and CompareVersionsDialog).
 * What it calls: api/chapterHistory.ts, then the autosave's keepMine() or the page's
 * replaceText().
 */
import { useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { keepUnpickedVersion, type ChapterWords } from '../api/chapterHistory';
import type { MyChapter } from '../api/chapters';

import type { SaveState } from './useAutosave';

/** What the choices need from the editor. */
export interface ConflictChoicesOptions {
  chapterCode: string;
  /** The autosave's state: the choices show while it is a conflict. */
  saveState: SaveState;
  /** Reads this device's title and words, as Markdown. */
  readDraft: () => ChapterWords;
  /** Saves this device's text over the server's version. */
  keepMine: (serverVersion: number) => Promise<void>;
  /** Shows the other device's text in place of this one's. */
  replaceText: (saved: {
    title: string;
    body: string;
    wordCount: number;
    version: number;
    layoutFields: unknown;
  }) => void;
}

/**
 * Runs a pick: keeps the losing version, then applies the pick. One pick runs at a time.
 *
 * @param chapterCode - the chapter
 * @param onPicked - called once the pick may be applied (the compare dialog closes)
 * @returns pick(losingWords, applyPick), isPicking and hasKeepFailed
 */
function usePick(chapterCode: string, onPicked: () => void) {
  const queryClient = useQueryClient();
  const [isPicking, setPicking] = useState(false);
  const [hasKeepFailed, setKeepFailed] = useState(false);

  /** losingWords is this device's text, or null for the draft the server holds. */
  async function pick(losingWords: ChapterWords | null, applyPick: () => void) {
    if (isPicking) return;
    setPicking(true);
    setKeepFailed(false);
    try {
      // Step 1: the version that loses goes in History; without that, nothing is applied.
      const isKept = await keepUnpickedVersion(await requireClient(), chapterCode, losingWords);
      if (!isKept) {
        setKeepFailed(true);
        return;
      }
      // Step 2: the pick itself, and History reads its list again next time.
      onPicked();
      applyPick();
      void queryClient.invalidateQueries({ queryKey: ['chapter-versions'] });
    } catch {
      // No connection, or the database refused: both texts stay and the screen says so.
      setKeepFailed(true);
    } finally {
      setPicking(false);
    }
  }

  return { pick, isPicking, hasKeepFailed, clearFailure: () => setKeepFailed(false) };
}

/**
 * The conflict's choices and the compare dialog's open state.
 *
 * @returns isComparing, openCompare, closeCompare, keepMine, keepOther, isPicking (a pick is
 *   running) and hasKeepFailed (History couldn't keep the other version; nothing changed)
 */
export function useConflictChoices(options: ConflictChoicesOptions) {
  const [isComparing, setComparing] = useState(false);
  const { pick, isPicking, hasKeepFailed, clearFailure } = usePick(options.chapterCode, () =>
    setComparing(false),
  );
  const serverVersion =
    options.saveState.kind === 'conflict' ? options.saveState.serverVersion : null;

  return {
    isComparing,
    isPicking,
    hasKeepFailed,
    openCompare: () => {
      clearFailure();
      setComparing(true);
    },
    closeCompare: () => setComparing(false),
    /** This device's text wins: the draft the server holds goes in History. */
    keepMine: () => {
      if (serverVersion === null) return;
      void pick(null, () => void options.keepMine(serverVersion));
    },
    /** The other device's text wins: this device's words go in History. */
    keepOther: (other: MyChapter) => {
      void pick(options.readDraft(), () =>
        options.replaceText({
          title: other.draftTitle,
          body: other.draftBody,
          wordCount: other.wordCount,
          version: other.draftVersion,
          // A recipe's or a how-to's boxes, or its next save would bring this device's back.
          layoutFields: other.draftLayoutFields,
        }),
      );
    },
  };
}

/** What useConflictChoices() returns, for the parts of the page that draw the choices. */
export type ConflictChoices = ReturnType<typeof useConflictChoices>;
