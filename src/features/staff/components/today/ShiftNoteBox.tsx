/**
 * ShiftNoteBox: shift notes on the Today page, the hand-over between the staff members on call
 * for removal orders (story S1-E11-50, STAFF-7; staff redesign approved by Robert, 27 Nov 2026).
 *
 * For staff who can see the on-call rota: the newest note at the top with who wrote it and when
 * (LatestShiftNote), and a "Shift note" box to leave one for the next person (ShiftNoteForm).
 * The writer can fix their note for an hour; nobody can delete one, and notes are kept 90 days.
 * Who shows it: StaffHomePage, above the Needs you list. What it calls: useMyStaffAccess (is the
 * person on the rota?) and useShiftNote → latest_staff_shift_note() and staff_shift_notes.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useMyStaffAccess } from '../../hooks/useMyStaffAccess';
import { useShiftNote } from '../../hooks/useShiftNote';

import { LatestShiftNote } from './LatestShiftNote';
import { ShiftNoteForm } from './ShiftNoteForm';

/** What the inside of the section needs. */
interface ShiftNoteContentProps {
  shiftNote: ReturnType<typeof useShiftNote>;
}

/**
 * The newest note, then the box (or the edit form in the note's place).
 *
 * @returns the note and the form
 */
function ShiftNoteContent({ shiftNote }: ShiftNoteContentProps) {
  const [isEditing, setIsEditing] = useState(false);
  const note = shiftNote.note;
  const editedNote = isEditing ? note : null;

  /** A save that worked closes an edit. */
  async function save(body: string) {
    if (editedNote !== null) await shiftNote.edit(editedNote.id, body);
    else await shiftNote.write(body);
    setIsEditing(false);
  }

  /** Opens the writer's own note for a change, clearing an old refusal first. */
  function startEdit() {
    shiftNote.resetSave();
    setIsEditing(true);
  }

  return (
    <>
      {note !== null && editedNote === null && <LatestShiftNote note={note} onEdit={startEdit} />}
      <ShiftNoteForm
        key={editedNote === null ? 'new' : `edit-${editedNote.id}`}
        initialBody={editedNote?.body ?? ''}
        isEditing={editedNote !== null}
        isSaving={shiftNote.isSaving}
        failure={shiftNote.saveFailure}
        onSave={save}
        onCancel={editedNote === null ? undefined : () => setIsEditing(false)}
      />
    </>
  );
}

/**
 * Renders the newest note and the box, or nothing for staff off the rota.
 *
 * @returns the shift notes section
 */
export function ShiftNoteBox() {
  const { t } = useTranslation('staff');
  const { access } = useMyStaffAccess();
  // Step 1: only staff who can see the on-call rota take part (the same rule as the database).
  const isOnRota = access.areas.some((allowed) => allowed.area === 'on_call_rota');
  const shiftNote = useShiftNote(isOnRota);
  if (!isOnRota || shiftNote.isLoading) return null;
  // Step 2: the heading, then the newest note and the box.
  return (
    <section aria-labelledby="shift-note-heading" className="flex flex-col gap-4">
      <h2 id="shift-note-heading" className="m-0 type-heading text-ink-heading">
        {t('shiftNote.heading')}
      </h2>
      <ShiftNoteContent shiftNote={shiftNote} />
    </section>
  );
}
