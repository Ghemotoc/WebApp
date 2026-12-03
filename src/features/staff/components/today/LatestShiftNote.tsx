/**
 * LatestShiftNote: the newest shift note at the top of Today, with who wrote it and when (story
 * S1-E11-50 criterion 2).
 *
 * "Read" folds the note to one line, remembered on this device until a newer note arrives; the
 * folded line's "Show" opens it again. The writer sees "Edit" during the first hour.
 * Who shows it: ShiftNoteBox. What it calls: lib/shiftNoteMemory.ts and relativeTime.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { useSession } from '@/features/auth/hooks/useSession';

import type { ShiftNote } from '../../api/shiftNotes';
import { readShiftNoteRead, writeShiftNoteRead } from '../../lib/shiftNoteMemory';
import { relativeTime } from '../../lib/todayTime';
import { dateLocaleFor } from '../../../../lib/romania-time';

/** What the note needs. */
interface LatestShiftNoteProps {
  note: ShiftNote;
  /** Opens the writer's edit form. */
  onEdit: () => void;
}

/**
 * Renders the note, open or folded.
 *
 * @returns the note's box
 */
export function LatestShiftNote({ note, onEdit }: LatestShiftNoteProps) {
  const { t, i18n } = useTranslation('staff');
  const { userId } = useSession();
  // Step 1: folded when the person marked this very note Read on this device.
  const [isRead, setIsRead] = useState(
    () => userId !== null && readShiftNoteRead(userId) === note.id,
  );
  const when = relativeTime(new Date(note.createdAt), new Date(), dateLocaleFor(i18n.language));
  const byline = t('shiftNote.byline', { handle: note.writerHandle, when });

  /** Step 2: Read folds the note and Show opens it again, both remembered. */
  function markRead(nowRead: boolean) {
    setIsRead(nowRead);
    if (userId !== null) writeShiftNoteRead(userId, nowRead ? note.id : null);
  }

  return (
    <section
      aria-label={t('shiftNote.latestLabel')}
      className="flex flex-col gap-2 rounded-card border border-border bg-surface p-4"
    >
      <p className="m-0 type-meta text-ink-muted">{byline}</p>
      {/* Step 3: the note itself, kept as written (line breaks included) unless folded. */}
      {!isRead && <p className="m-0 type-body whitespace-pre-line text-ink">{note.body}</p>}
      <div className="flex flex-wrap gap-2">
        <Button variant="secondary" onClick={() => markRead(!isRead)}>
          {isRead ? t('shiftNote.show') : t('shiftNote.read')}
        </Button>
        {note.canEdit && (
          <Button variant="secondary" onClick={onEdit}>
            {t('shiftNote.edit')}
          </Button>
        )}
      </div>
    </section>
  );
}
