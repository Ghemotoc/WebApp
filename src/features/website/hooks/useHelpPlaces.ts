/**
 * useHelpPlaces: the groups of Help and the three pages in its note, for the staff editor
 * (S1-E20-04).
 *
 * Who calls it: HelpEditor. What it calls: api/staff/helpPlaces.ts. After a change it reads the
 * places again, and the website's own copy of Help, so staff see the change straight away.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { HelpGroupKey } from '@/schemas/websiteContent';

import { fetchHelpPlaces, saveHelpGroup, saveHelpNote } from '../api/staff/helpPlaces';

const helpPlacesKey = ['staff-help-places'];

/** One change: a page's group, or the pages in the note. */
type Change =
  { kind: 'group'; pageKey: string; group: HelpGroupKey } | { kind: 'note'; pageKeys: string[] };

/**
 * Reads the places and offers the two changes.
 *
 * @returns groups, groupOf (page address to group) and note, all empty while loading or after a
 *   failed read (then loadFailed is true); setGroup and setNote, which never throw; isSaving; and
 *   saved ('group' or 'note' after a change that worked) and failed (which change didn't work)
 */
export function useHelpPlaces() {
  const queryClient = useQueryClient();
  const places = useQuery({
    queryKey: helpPlacesKey,
    retry: false,
    queryFn: async () => fetchHelpPlaces(await requireClient()),
  });
  const change = useMutation({
    mutationFn: async (wanted: Change) => {
      const client = await requireClient();
      if (wanted.kind === 'group') await saveHelpGroup(client, wanted.pageKey, wanted.group);
      else await saveHelpNote(client, wanted.pageKeys);
    },
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: helpPlacesKey });
      await queryClient.invalidateQueries({ queryKey: ['website-content'] });
    },
  });
  /** Runs a change. A refusal is kept in `failed`, so nobody has to catch it. */
  const run = (wanted: Change) => change.mutateAsync(wanted).catch(() => undefined);
  const groupOf: Partial<Record<string, HelpGroupKey>> = places.data?.pages ?? {};
  return {
    groups: places.data?.groups ?? [],
    groupOf,
    note: places.data?.note ?? [],
    loadFailed: places.isError,
    setGroup: (pageKey: string, group: HelpGroupKey) => run({ kind: 'group', pageKey, group }),
    setNote: (pageKeys: string[]) => run({ kind: 'note', pageKeys }),
    isSaving: change.isPending,
    saved: change.isSuccess ? change.variables.kind : null,
    failed: change.isError ? change.variables.kind : null,
  };
}

/** What the hook gives, for the components that receive it. */
export type HelpPlacesState = ReturnType<typeof useHelpPlaces>;
