/**
 * useRecordSections: which folding sections of a record page are open, remembered per person and
 * per kind of record (story S1-E11-48, STAFF-6; staff redesign approved by Robert, 27 Nov 2026).
 *
 * Each section has its own default (a case opens Reported content, Reporter's note and Decide,
 * and keeps Account history and the statement closed); once a person opens or closes a section,
 * that choice wins on every record of the same kind. The change shows at once and goes back if
 * the save fails, with saveFailed for a plain message.
 * Who calls it: components/record/RecordPage.tsx. What it calls: api/staffPreferences.ts (the
 * caller's own staff_preferences row).
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchRecordSections,
  saveRecordSections,
  type RecordPageKind,
  type RecordSectionsChoice,
} from '../api/staffPreferences';

import { requireStaffClient } from './requireStaffClient';

/** One section as the page defines it: its name in the database and whether it starts open. */
export interface RecordSectionDefault {
  id: string;
  isOpenByDefault: boolean;
}

/**
 * Works out the new choices after some sections were opened or closed.
 *
 * @param before - every remembered choice
 * @param kind - the kind of record page
 * @param changed - the sections that changed, each with its new state
 * @returns the choices to save
 */
export function withSectionsChanged(
  before: RecordSectionsChoice,
  kind: RecordPageKind,
  changed: Record<string, boolean>,
): RecordSectionsChoice {
  return { ...before, [kind]: { ...(before[kind] ?? {}), ...changed } };
}

/**
 * Follows a record page's sections.
 *
 * @param kind - the kind of record page ('case', 'account' and so on)
 * @param sections - the page's sections with their defaults
 * @returns isOpen(id), setOpen(changes), openAll(), closeAll() and saveFailed
 */
export function useRecordSections(kind: RecordPageKind, sections: RecordSectionDefault[]) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const queryKey = ['staff-record-sections', userId];

  // Step 1: the remembered choices; until they are read, every section takes its default.
  const query = useQuery({
    queryKey,
    enabled: userId !== null,
    staleTime: Infinity,
    queryFn: async () => fetchRecordSections(await requireStaffClient()),
  });
  const choice = query.data ?? {};

  // Step 2: a change shows at once and goes back if the save fails.
  const save = useMutation({
    mutationFn: async (next: RecordSectionsChoice) => {
      if (userId === null) throw new Error('Not signed in.');
      await saveRecordSections(await requireStaffClient(), userId, next);
    },
    onMutate: (next: RecordSectionsChoice) => {
      const before = queryClient.getQueryData<RecordSectionsChoice>(queryKey);
      queryClient.setQueryData(queryKey, next);
      return { before };
    },
    onError: (_error, _next, context) => queryClient.setQueryData(queryKey, context?.before),
  });

  /** Whether a section is open: the person's choice, else the page's default. */
  function isOpen(id: string): boolean {
    const remembered = choice[kind]?.[id];
    if (remembered !== undefined) return remembered;
    return sections.find((section) => section.id === id)?.isOpenByDefault ?? true;
  }

  /** Opens or closes some sections and remembers it. */
  function setOpen(changed: Record<string, boolean>) {
    save.mutate(withSectionsChanged(choice, kind, changed));
  }

  /** Sets every section of the page to one state (Open all, Close all). */
  function setEvery(state: boolean) {
    setOpen(Object.fromEntries(sections.map((section) => [section.id, state])));
  }

  return {
    isOpen,
    setOpen,
    openAll: () => setEvery(true),
    closeAll: () => setEvery(false),
    saveFailed: save.isError,
  };
}
