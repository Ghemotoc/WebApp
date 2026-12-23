/**
 * pictureCardNoteStyles: what the picture cards' notes share (S1-E11-92; a file of its own since
 * S1-E11-97, when the notes became two files).
 * Who uses it: PictureCardNote and PictureCardPlanNotes. What it calls: nothing.
 */

/** The note's own box. */
export const noteClass = 'm-0 rounded-card bg-paper p-4 type-label text-ink-heading';

/** What each note needs: the card's items. */
export interface NoteProps {
  items: readonly string[];
}
