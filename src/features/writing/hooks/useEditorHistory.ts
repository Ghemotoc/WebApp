/**
 * useEditorHistory: ties History (NEWLOOK-7b, board D20) to the open chapter editor: opening it
 * (after saving what is on screen), the text of Now to compare with, the restore, the bar's
 * "comparing with Yesterday, 21:40" and the line the editor shows once a version is back.
 * Who calls it: ChapterEditorPage. What it calls: useChapterHistory and useHistoryRestore.
 */
import { useState } from 'react';

import type { ChapterVersionSummary } from '../api/chapterHistory';
import { markdownToPlainText } from '../lib/chapterMarkdown';
import { versionMoment } from '../lib/versionMoment';
import { useEditorTranslation } from '../registerEditorTranslations';

import { useChapterHistory } from './useChapterHistory';
import { useHistoryRestore } from './useHistoryRestore';

/** What History needs from the editor. */
export interface EditorForHistory {
  chapterCode: string;
  /** The chapter's Markdown on screen now. */
  readBody: () => string;
  saveNow: () => Promise<void>;
  isAllSaved: () => boolean;
  readVersion: () => number;
  applyRestored: (restored: {
    title: string;
    body: string;
    version: number;
    wordCount: number;
  }) => void;
}

/**
 * History beside the editor.
 *
 * @returns history (the list and the choice), restoring (restore, isRestoring, problem),
 *   openHistory, nowText, comparingWith (the bar's moment, or null) and restoredNotice
 */
export function useEditorHistory(editor: EditorForHistory) {
  const { t, i18n } = useEditorTranslation();
  const history = useChapterHistory(editor.chapterCode);
  const [restoredNotice, setRestoredNotice] = useState<string | null>(null);
  const restoring = useHistoryRestore({
    history,
    saveFirst: async () => {
      await editor.saveNow();
      return editor.isAllSaved();
    },
    readVersion: editor.readVersion,
    applyRestored: editor.applyRestored,
    onRestored: (version: ChapterVersionSummary) => {
      setRestoredNotice(
        t('history.restoredNotice', { moment: versionMoment(version.createdAt, i18n.language) }),
      );
      history.close();
    },
  });
  // The text of Now, read as History opens: nothing can be typed while it is open.
  const [nowText, setNowText] = useState('');
  return {
    history,
    restoring,
    nowText,
    restoredNotice,
    /** Saves what is on screen, so Now is the saved draft, and opens History. */
    openHistory: () => {
      void editor.saveNow();
      setRestoredNotice(null);
      restoring.clearProblem();
      setNowText(markdownToPlainText(editor.readBody()));
      history.open();
    },
    comparingWith:
      history.chosen === null ? null : versionMoment(history.chosen.createdAt, i18n.language),
  };
}
