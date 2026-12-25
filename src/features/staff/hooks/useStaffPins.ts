/**
 * useStaffPins: the pages a staff member pinned to the top of the side menu, and pinning and
 * unpinning with "Pinned. Undo" and "Unpinned. Undo" (story S1-E11-42, criteria 1 and 2).
 *
 * Who calls it: components/StaffPinnedList.tsx (the menu's Pinned list) and
 * components/StaffPinButton.tsx (the Pin button beside a page's title).
 * What it calls: api/staffPreferences.ts; the shared Undo note (src/lib/undo/).
 * The list changes on screen at once and goes back if the database refuses, with a plain message.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useUndo } from '@/lib/undo/useUndo';

import { fetchStaffPins, MOST_PINS, saveStaffPins } from '../api/staffPreferences';

import { requireStaffClient } from './requireStaffClient';

/** What the hook gives. */
export interface StaffPins {
  /** The pinned addresses, oldest first. */
  pins: string[];
  /** True once the person has MOST_PINS pins. */
  isFull: boolean;
  /** True when the last change was refused (shown as a plain message). */
  saveFailed: boolean;
  pin: (href: string) => void;
  unpin: (href: string) => void;
}

/**
 * Loads and changes the pins.
 *
 * @returns the pins and the two actions
 */
export function useStaffPins(): StaffPins {
  const { t } = useTranslation('staff');
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const { offerUndo } = useUndo();
  const queryKey = ['staff-pins', userId];
  const query = useQuery({
    queryKey,
    enabled: userId !== null,
    staleTime: Infinity,
    queryFn: async () => fetchStaffPins(await requireStaffClient()),
  });
  const pins = query.data ?? [];

  // Step 1: save a new list, showing it at once and putting the old one back on a refusal.
  // Saves run one after another: a quick Undo could otherwise reach the database before the pin it
  // takes back, and the page would stay pinned there.
  const save = useMutation({
    scope: { id: 'staff-pins' },
    mutationFn: async (next: string[]) => {
      if (userId === null) throw new Error('Not signed in.');
      await saveStaffPins(await requireStaffClient(), userId, next);
    },
    onMutate: (next) => {
      const before = queryClient.getQueryData<string[]>(queryKey) ?? [];
      queryClient.setQueryData(queryKey, next);
      return { before };
    },
    onError: (_error, _next, context) => queryClient.setQueryData(queryKey, context?.before ?? []),
  });

  /** Saves a list and waits, for Undo (which shows its own failure line). */
  async function saveNow(next: string[]) {
    await save.mutateAsync(next);
  }

  return {
    pins,
    isFull: pins.length >= MOST_PINS,
    saveFailed: save.isError,
    pin: (href) => {
      if (pins.includes(href) || pins.length >= MOST_PINS) return;
      const before = pins;
      save.mutate([...pins, href]);
      offerUndo({ message: t('pins.pinnedNote'), undo: () => saveNow(before) });
    },
    unpin: (href) => {
      const before = pins;
      save.mutate(pins.filter((pinned) => pinned !== href));
      offerUndo({ message: t('pins.unpinnedNote'), undo: () => saveNow(before) });
    },
  };
}
