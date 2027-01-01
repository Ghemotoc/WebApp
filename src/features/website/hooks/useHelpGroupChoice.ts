/**
 * useHelpGroupChoice: keeps the group of the help page being written (S1-E20-04). A page that exists
 * moves at once. A new page has no address yet, so its group is saved after its first save.
 * Who calls it: HelpPageForm. What it calls: setGroup() of useHelpPlaces.
 */
import { useState } from 'react';

import type { HelpGroupKey } from '@/schemas/websiteContent';

import type { HelpPlacesState } from './useHelpPlaces';
import type { EditorAction, WebsiteEditorState } from './useWebsiteEditor';

/**
 * Follows the choice.
 *
 * @param places - the groups and which page is in which
 * @param entryKey - the page's address, or null for a new page
 * @returns chosen (the group, or null), choose(group), and savingWith(state, address): the editor's
 *   state whose act() also puts a new page in its group once the page is saved
 */
export function useHelpGroupChoice(places: HelpPlacesState, entryKey: string | null) {
  const [newGroup, setNewGroup] = useState<HelpGroupKey | null>(null);
  return {
    chosen: entryKey === null ? newGroup : (places.groupOf[entryKey] ?? null),
    choose(group: HelpGroupKey) {
      if (entryKey === null) setNewGroup(group);
      else void places.setGroup(entryKey, group);
    },
    savingWith(state: WebsiteEditorState, address: string): WebsiteEditorState {
      if (entryKey !== null || newGroup === null) return state;
      return {
        ...state,
        act: async (action: EditorAction) => {
          const worked = await state.act(action);
          if (worked) await places.setGroup(address, newGroup);
          return worked;
        },
      };
    },
  };
}
