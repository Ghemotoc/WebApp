/**
 * useChapterLayout: a chapter's Layout in the editor, Prose, Play or Poem (LAYOUTS-1; boards
 * D14-EditorPlay and D15-EditorPoem; it replaces MUST-2's Poem switch), plus Recipe on
 * Non-fiction chapters while the `recipe_templates` flag is on (COOK-2a, board K04).
 *
 * The choice changes at once on screen (the editor's Enter and paste follow it straight away) and
 * is saved in the background. If the save fails, it goes back and says so, so the writer is never
 * left believing readers will see a layout they won't.
 * The page hears each switch (onSwitch) so the words can move between the text and the recipe's
 * boxes, and each save (onSaved), so the recipe's fields save once the database holds the new
 * layout.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: setChapterLayout() →
 * set_chapter_layout(), then refreshes the chapter list (useChapterProgress); offeredLayouts()
 * with the flag from useFeatureFlags.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { chapterProgressQueryKey } from '@/features/atlas/api/chapterPlans';
import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import {
  offeredLayouts,
  setChapterLayout,
  type ChapterLayout,
  type MyChapter,
} from '../api/chapters';

/** What the Layout choice needs (LayoutChoice). */
export interface ChapterLayoutState {
  layout: ChapterLayout;
  /** The layouts this chapter may switch to, in the order the choice shows them. */
  offered: readonly ChapterLayout[];
  change: (next: ChapterLayout) => void;
  isSaving: boolean;
  hasFailed: boolean;
}

/**
 * The most layouts shown side by side where room is short (the paper on a phone, the bar on a
 * small laptop). Any more, as Recipe and How-to make on Non-fiction, become a drop-down (COOK-QA).
 */
export const MAXIMUM_SIDE_BY_SIDE_LAYOUTS = 3;

/** What the page hears about a switch. */
export interface ChapterLayoutOptions {
  /** Called the moment the writer switches, before the save. */
  onSwitch?: (next: ChapterLayout, before: ChapterLayout) => void;
  /** Called once the database holds the new layout. */
  onSaved?: (layout: ChapterLayout) => void;
}

/**
 * Starts the choice from the chapter as loaded.
 *
 * @param chapter - the chapter being edited
 * @param options - onSwitch and onSaved, both optional
 * @returns the layout, the layouts offered, change(next), isSaving and hasFailed
 */
export function useChapterLayout(
  chapter: MyChapter,
  options: ChapterLayoutOptions = {},
): ChapterLayoutState {
  const [layout, setLayout] = useState(chapter.layout);
  // COOK-2a: Recipe shows on Non-fiction chapters while the flag is on (off until COOK-QA).
  const { isOn } = useFeatureFlags();
  const offered = offeredLayouts({
    categorySlug: chapter.story.categorySlug,
    recipesOn: isOn('recipe_templates', false),
    current: layout,
  });
  const queryClient = useQueryClient();
  const { userId } = useSession();
  const saving = useMutation({
    mutationFn: async (next: ChapterLayout) => {
      const outcome = await setChapterLayout(await requireClient(), chapter.code, next);
      if (outcome !== 'ok') throw new Error('The chapter could not be found.');
    },
    // The chapter list beside the editor shows each chapter's layout, so it reads again once saved.
    onSuccess: (_data, saved) => {
      options.onSaved?.(saved);
      return queryClient.invalidateQueries({
        queryKey: chapterProgressQueryKey(userId, chapter.story.slug),
      });
    },
  });

  /** A change: shown at once, saved after; put back if the save fails. */
  function change(next: ChapterLayout) {
    // A second change while the first saves would only race it, and the same choice does nothing.
    if (saving.isPending || next === layout) return;
    const before = layout;
    setLayout(next);
    options.onSwitch?.(next, before);
    // A failed save only puts the choice back: the words stay where the switch put them, and
    // the hidden side still holds what it had, so nothing is lost either way.
    saving.mutate(next, { onError: () => setLayout(before) });
  }

  return { layout, offered, change, isSaving: saving.isPending, hasFailed: saving.isError };
}
