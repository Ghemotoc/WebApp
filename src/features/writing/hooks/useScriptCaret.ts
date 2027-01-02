/**
 * useScriptCaret: what the script editor's screen parts need after every change (S1-E3-25): which
 * line the caret is in (the toolbar's pressed button, the tag in the margin) and the footer's
 * counts ("2 scenes · 4 lines"). It answers nothing while the chapter isn't a script.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: scriptMode.ts and
 * scriptDocument.ts.
 */
import type { Editor } from '@tiptap/react';
import { useEffect, useState } from 'react';

import type { ScriptKind } from '@/lib/chapter-script-blocks';

import type { EditorNode } from '../lib/chapterMarkdown';
import { countScriptLines, type ScriptCounts } from '../lib/scriptDocument';
import { currentScriptLine } from '../lib/scriptMode';

/** The script editor's state after the latest change. */
export interface ScriptCaret {
  /** The kind of line the caret is in, or null (outside a script, or in a list). */
  kind: ScriptKind | null;
  /** Where that line starts, for placing the tag beside it. */
  blockPosition: number;
  counts: ScriptCounts;
}

/** The state when the chapter isn't a script. */
const notAScript: ScriptCaret = {
  kind: null,
  blockPosition: -1,
  counts: { scenes: 0, lines: 0 },
};

/** Reads the state from the editor as it is now. */
function readCaret(editor: Editor): ScriptCaret {
  const line = currentScriptLine(editor.state);
  return {
    kind: line?.kind ?? null,
    blockPosition: line?.blockPosition ?? -1,
    counts: countScriptLines(editor.getJSON() as EditorNode),
  };
}

/**
 * Follows the caret and the counts in a script.
 *
 * @param editor - the chapter editor (null until TipTap is ready)
 * @param isScript - true when the chapter's layout is Script
 * @returns the state, refreshed after every change
 */
export function useScriptCaret(editor: Editor | null, isScript: boolean): ScriptCaret {
  const [caret, setCaret] = useState<ScriptCaret>(notAScript);
  useEffect(() => {
    if (editor === null || !isScript) {
      setCaret(notAScript);
      return;
    }
    const follow = () => setCaret(readCaret(editor));
    follow();
    editor.on('transaction', follow);
    return () => {
      editor.off('transaction', follow);
    };
  }, [editor, isScript]);
  return caret;
}
