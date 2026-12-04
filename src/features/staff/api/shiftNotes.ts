/**
 * shiftNotes: the database calls behind shift notes, the hand-over from the staff member on call
 * to the next one (story S1-E11-50, STAFF-7).
 *
 * Who calls it: hooks/useShiftNote.ts, for components/today/ShiftNoteBox.tsx on the Today page.
 * What it calls: latest_staff_shift_note() and the staff_shift_notes table, whose row-level
 * security lets only staff on the on-call rota read and write, and only the writer change a note
 * within an hour (…_s1_e11_50_shift_notes.sql).
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The longest note the database accepts (staff_shift_notes_body_length). */
export const shiftNoteMaximumLength = 1000;

/** The newest note, as the top of Today shows it. */
export interface ShiftNote {
  id: string;
  body: string;
  /** The writer's username. */
  writerHandle: string;
  createdAt: string;
  updatedAt: string;
  /** True when the signed-in person wrote it. */
  isMine: boolean;
  /** True while the writer may still change it (the first hour). */
  canEdit: boolean;
}

/** Why a call failed, in words the box can explain. */
export type ShiftNoteFailure = 'not_allowed' | 'empty_or_long' | 'unreachable';

/** The error a refused call throws. */
export class ShiftNoteError extends Error {
  constructor(public readonly failure: ShiftNoteFailure) {
    super(`Shift note call failed: ${failure}`);
  }
}

/**
 * Turns a database error code into a failure the box explains.
 *
 * @param code - the Postgres error code, if any
 * @returns the failure
 */
function failureFromCode(code: string | undefined): ShiftNoteFailure {
  if (code === '42501') return 'not_allowed';
  if (code === '23514') return 'empty_or_long';
  return 'unreachable';
}

/**
 * Reads the newest shift note.
 *
 * @param client - the Supabase client
 * @returns the note, or null when there is none yet (or the person isn't on the rota)
 * @throws ShiftNoteError when the read fails
 */
export async function fetchLatestShiftNote(client: AppSupabaseClient): Promise<ShiftNote | null> {
  // Step 1: the database picks the newest note the person may see.
  const { data, error } = await client.rpc('latest_staff_shift_note');
  if (error !== null) throw new ShiftNoteError(failureFromCode(error.code));
  // Step 2: no row means no note yet.
  const row = data[0];
  if (row === undefined) return null;
  return {
    id: row.id,
    body: row.body,
    writerHandle: row.writer_handle,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    isMine: row.is_mine,
    canEdit: row.can_edit,
  };
}

/**
 * Leaves a new note for the next person on call.
 *
 * @param client - the Supabase client
 * @param body - the note, 1 to 1,000 characters
 * @throws ShiftNoteError when the database refuses it
 */
export async function writeShiftNote(client: AppSupabaseClient, body: string): Promise<void> {
  // The writer and the time are set by the database, never sent from here.
  const { error } = await client.from('staff_shift_notes').insert({ body: body.trim() });
  if (error !== null) throw new ShiftNoteError(failureFromCode(error.code));
}

/**
 * Changes the person's own note, within the hour after writing it.
 *
 * @param client - the Supabase client
 * @param noteId - the note's ID
 * @param body - the new text
 * @throws ShiftNoteError when the database refuses it or the hour has passed
 */
export async function editShiftNote(
  client: AppSupabaseClient,
  noteId: string,
  body: string,
): Promise<void> {
  // Step 1: the row-level security lets only the writer change it, and only for an hour.
  const { data, error } = await client
    .from('staff_shift_notes')
    .update({ body: body.trim() })
    .eq('id', noteId)
    .select('id');
  if (error !== null) throw new ShiftNoteError(failureFromCode(error.code));
  // Step 2: no row changed means the hour has passed (or it isn't theirs).
  if (data.length === 0) throw new ShiftNoteError('not_allowed');
}
