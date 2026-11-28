/**
 * usePoemAlignment: a poem's alignment in the editor, Left or Centre (LAYOUTS-4; board
 * D15-EditorPoem: the "This poem" panel's Alignment and the bar's Align left and Centre buttons).
 *
 * Like the Layout choice (useChapterLayout), the change shows at once on the paper and is saved
 * in the background; if the save fails it goes back and says so, so the writer never believes
 * readers will see a centred poem they won't.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: setChapterPoemAlignment() →
 * set_chapter_poem_alignment().
 */
import { useMutation } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { setChapterPoemAlignment, type MyChapter, type PoemAlignment } from '../api/chapters';

/** What the panel and the bar need. */
export interface PoemAlignmentState {
  alignment: PoemAlignment;
  change: (next: PoemAlignment) => void;
  isSaving: boolean;
  hasFailed: boolean;
}

/**
 * Starts the alignment from the chapter as loaded.
 *
 * @param chapter - the chapter being edited
 * @returns the alignment, change(next), isSaving and hasFailed
 */
export function usePoemAlignment(chapter: MyChapter): PoemAlignmentState {
  const [alignment, setAlignment] = useState(chapter.poemAlignment);
  const saving = useMutation({
    mutationFn: async (next: PoemAlignment) => {
      const outcome = await setChapterPoemAlignment(await requireClient(), chapter.code, next);
      if (outcome !== 'ok') throw new Error('The chapter could not be found.');
    },
  });

  /** A change: shown at once, saved after; put back if the save fails. */
  function change(next: PoemAlignment) {
    // The same choice does nothing, and a second change while the first saves would race it.
    if (saving.isPending || next === alignment) return;
    const before = alignment;
    setAlignment(next);
    saving.mutate(next, { onError: () => setAlignment(before) });
  }

  return { alignment, change, isSaving: saving.isPending, hasFailed: saving.isError };
}
