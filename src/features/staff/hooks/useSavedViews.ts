/**
 * useSavedViews: a staff member's own named views of one staff list (story S1-E11-54, STAFF-6;
 * staff redesign approved by Robert, 27 Nov 2026).
 *
 * "Save view" keeps the list's current choices under a name, as a tab only that person sees;
 * Rename changes the name; Delete removes it at once and offers "Deleted. Undo" for 8 seconds
 * (design books item 14), which puts it back where it was. Changes show at once and go back if
 * the save fails, with saveFailed for a plain message.
 * Who calls it: components/list/SavedViewTabs.tsx. What it calls: api/staffPreferences.ts (the
 * caller's own staff_preferences row) and the shared undo note (useUndo).
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useUndo } from '@/lib/undo/useUndo';

import {
  fetchSavedViews,
  saveSavedViews,
  type SavedView,
  type SavedViewList,
  type SavedViewsChoice,
} from '../api/staffPreferences';

import { requireStaffClient } from './requireStaffClient';

/** The most views one list keeps per person (the table refuses a 21st). */
export const MOST_SAVED_VIEWS = 20;

/**
 * Gives every list back with one list's views replaced.
 *
 * @param before - every saved view
 * @param list - the list that changed
 * @param views - its new views
 * @returns the views to save
 */
export function withListViews(
  before: SavedViewsChoice,
  list: SavedViewList,
  views: SavedView[],
): SavedViewsChoice {
  return { ...before, [list]: views };
}

/**
 * Puts a deleted view back at its old place (Undo).
 *
 * @param views - the list's views now
 * @param view - the deleted view
 * @param index - where it was
 * @returns the views with it back
 */
export function withViewRestored(views: SavedView[], view: SavedView, index: number): SavedView[] {
  const restored = [...views];
  restored.splice(Math.min(index, restored.length), 0, view);
  return restored;
}

/**
 * Makes an id for a new view: short, plain and different from the list's other ids.
 *
 * @returns an id such as "v-1k2j3h"
 */
function newViewId(): string {
  return `v-${Date.now().toString(36)}-${Math.floor(Math.random() * 1296).toString(36)}`;
}

/**
 * Follows one list's saved views.
 *
 * @param list - the staff list ('queue' and so on)
 * @returns views, saveView(name, filters), renameView(id, name), deleteView(id), isFull and
 *   saveFailed
 */
export function useSavedViews(list: SavedViewList) {
  const { userId } = useSession();
  const { t } = useTranslation('staff');
  const { offerUndo } = useUndo();
  const queryClient = useQueryClient();
  const queryKey = ['staff-saved-views', userId];

  // Step 1: the person's views; none until they are read.
  const query = useQuery({
    queryKey,
    enabled: userId !== null,
    staleTime: Infinity,
    queryFn: async () => fetchSavedViews(await requireStaffClient()),
  });
  const views = query.data?.[list] ?? [];

  // Step 2: a change shows at once and goes back if the save fails.
  const save = useMutation({
    mutationFn: async (next: SavedViewsChoice) => {
      if (userId === null) throw new Error('Not signed in.');
      await saveSavedViews(await requireStaffClient(), userId, next);
    },
    onMutate: (next: SavedViewsChoice) => {
      const before = queryClient.getQueryData<SavedViewsChoice>(queryKey);
      queryClient.setQueryData(queryKey, next);
      return { before };
    },
    onError: (_error, _next, context) => queryClient.setQueryData(queryKey, context?.before),
  });

  /** Saves this list's views as given, keeping every other list's. */
  function saveList(next: SavedView[]) {
    const current = queryClient.getQueryData<SavedViewsChoice>(queryKey) ?? {};
    return save.mutateAsync(withListViews(current, list, next));
  }

  /** Deletes a view at once and offers Undo, which puts it back where it was. */
  async function deleteView(id: string) {
    const index = views.findIndex((view) => view.id === id);
    const deleted = views[index];
    if (deleted === undefined) return;
    await saveList(views.filter((view) => view.id !== id));
    offerUndo({
      message: t('list.views.deleted'),
      undo: async () => {
        const now = queryClient.getQueryData<SavedViewsChoice>(queryKey)?.[list] ?? [];
        await saveList(withViewRestored(now, deleted, index));
      },
    });
  }

  return {
    views,
    saveView: async (name: string, filters: Record<string, string>) => {
      const view = { id: newViewId(), name, filters };
      await saveList([...views, view]);
      return view;
    },
    renameView: (id: string, name: string) =>
      saveList(views.map((view) => (view.id === id ? { ...view, name } : view))),
    deleteView,
    isFull: views.length >= MOST_SAVED_VIEWS,
    saveFailed: save.isError,
  };
}
