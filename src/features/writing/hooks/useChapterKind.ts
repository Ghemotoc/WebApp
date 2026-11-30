/**
 * useChapterKind: what a chapter is in the editor: a numbered chapter, a prologue, an epilogue or
 * another kind (bundle CHAPTER-KINDS; Robert, 30 Nov 2026: "let people choose on the side what
 * they want this to be").
 *
 * Like the Layout (useChapterLayout), the choice changes at once on screen and is saved in the
 * background; if the save fails, it goes back and says so, so the writer never believes readers
 * see a kind they won't.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: setChapterKind() →
 * set_chapter_kind(), then refreshes the chapter list beside the editor (useChapterProgress).
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { chapterProgressQueryKey } from '@/features/atlas/api/chapterPlans';
import { useSession } from '@/features/auth/hooks/useSession';
import type { ChapterKind } from '@/lib/chapter-kinds';

import { setChapterKind, type MyChapter } from '../api/chapters';

/** What the Kind choice and the chapter's heading need. */
export interface ChapterKindState {
  kind: ChapterKind;
  /** The number the chapter has, or would have, as a chapter (MyChapter.numberAsChapter). */
  numberAsChapter: number;
  change: (next: ChapterKind) => void;
  isSaving: boolean;
  hasFailed: boolean;
}

/**
 * Starts the choice from the chapter as loaded.
 *
 * @param chapter - the chapter being edited
 * @returns the kind, the number as a chapter, change(next), isSaving and hasFailed
 */
export function useChapterKind(chapter: MyChapter): ChapterKindState {
  const [kind, setKind] = useState(chapter.kind);
  const queryClient = useQueryClient();
  const { userId } = useSession();
  const saving = useMutation({
    mutationFn: async (next: ChapterKind) => {
      const outcome = await setChapterKind(await requireClient(), chapter.code, next);
      if (outcome !== 'ok') throw new Error('The chapter could not be found.');
    },
    // The chapter list beside the editor names each chapter, so it reads again once saved.
    onSuccess: () =>
      queryClient.invalidateQueries({
        queryKey: chapterProgressQueryKey(userId, chapter.story.slug),
      }),
  });

  /** A change: shown at once, saved after; put back if the save fails. */
  function change(next: ChapterKind) {
    if (saving.isPending || next === kind) return;
    const before = kind;
    setKind(next);
    saving.mutate(next, { onError: () => setKind(before) });
  }

  return {
    kind,
    numberAsChapter: chapter.numberAsChapter,
    change,
    isSaving: saving.isPending,
    hasFailed: saving.isError,
  };
}
