/**
 * useShiftNote: the newest shift note and the actions on it, for the Today page (story
 * S1-E11-50, STAFF-7).
 *
 * Who calls it: components/today/ShiftNoteBox.tsx. What it calls: api/shiftNotes.ts through
 * TanStack Query; after a write or an edit it reads the newest note again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import {
  editShiftNote,
  fetchLatestShiftNote,
  ShiftNoteError,
  writeShiftNote,
  type ShiftNoteFailure,
} from '../api/shiftNotes';

import { requireStaffClient } from './requireStaffClient';

/** The query's key, shared by the read and the writes. */
const shiftNoteKey = ['staff-shift-note'];

/**
 * Names a failed call in the words the box uses.
 *
 * @param error - what was thrown, or null
 * @returns the failure, or null when nothing failed
 */
function failureOf(error: unknown): ShiftNoteFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof ShiftNoteError ? error.failure : 'unreachable';
}

/**
 * Follows the newest note.
 *
 * @param isOnRota - true when the person may see the on-call rota; otherwise nothing is read
 * @returns note (null when none), isLoading, write(body), edit(id, body), isSaving and failure
 */
export function useShiftNote(isOnRota: boolean) {
  const queryClient = useQueryClient();

  // Step 1: the newest note, read only for staff on the rota.
  const query = useQuery({
    queryKey: shiftNoteKey,
    enabled: isOnRota,
    queryFn: async () => fetchLatestShiftNote(await requireStaffClient()),
  });

  // Step 2: a new note or an edit, then the newest note again.
  const save = useMutation({
    mutationFn: async (change: { noteId: string | null; body: string }) => {
      const client = await requireStaffClient();
      if (change.noteId === null) await writeShiftNote(client, change.body);
      else await editShiftNote(client, change.noteId, change.body);
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: shiftNoteKey }),
  });

  return {
    note: query.data ?? null,
    isLoading: query.isPending && isOnRota,
    loadFailure: failureOf(query.error),
    write: (body: string) => save.mutateAsync({ noteId: null, body }),
    edit: (noteId: string, body: string) => save.mutateAsync({ noteId, body }),
    isSaving: save.isPending,
    saveFailure: failureOf(save.error),
    resetSave: save.reset,
  };
}
