/**
 * useCastFocus: what the reader points at and what they picked on the relationship map (story
 * S1-E17-39).
 *
 * Pointing (the mouse over a name, or the keyboard on it) lasts as long as it lasts. A pick stays
 * until it is pressed again, "Show everyone", Escape or a press on the empty map. A person and a
 * kind are never picked together: the newer pick replaces the older one.
 * Who calls it: RelationshipMap. What it calls: nothing.
 */
import { useCallback, useEffect, useState } from 'react';

import type { CastPick } from '../lib/castFocus';
import type { RelationshipCategory } from '../lib/relationshipCategories';

/** What the hook gives. */
export interface CastFocus {
  /** What was picked. */
  pick: CastPick;
  /** What stands out now: the person pointed at, else the pick. */
  shown: CastPick;
  /** Starts pointing at a person, or stops with null. */
  pointAt: (id: string | null) => void;
  /** Picks a person, or lets go of them when they are picked already. */
  togglePerson: (id: string) => void;
  /** Picks a kind of relationship, or lets go of it. */
  toggleKind: (category: RelationshipCategory) => void;
  /** Back to everybody. */
  clear: () => void;
}

/**
 * Keeps the state.
 *
 * @returns what is picked and shown, and how to change it
 */
export function useCastFocus(): CastFocus {
  const [pick, setPick] = useState<CastPick>(null);
  const [pointed, pointAt] = useState<string | null>(null);
  /** Lets go of the pick and of the pointing, so the whole map is back at once. */
  const clear = useCallback(() => {
    setPick(null);
    pointAt(null);
  }, []);

  // Escape clears, unless a dialog is open over the page: then Escape belongs to the dialog.
  const isPicked = pick !== null;
  useEffect(() => {
    if (!isPicked) return undefined;
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== 'Escape' || document.querySelector('dialog[open]') !== null) return;
      clear();
    };
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  }, [isPicked, clear]);

  return {
    pick,
    shown: pointed === null ? pick : { type: 'person', id: pointed },
    pointAt,
    togglePerson: (id) => {
      if (pick?.type === 'person' && pick.id === id) clear();
      else setPick({ type: 'person', id });
    },
    toggleKind: (category) => {
      if (pick?.type === 'kind' && pick.category === category) clear();
      else setPick({ type: 'kind', category });
    },
    clear,
  };
}
