/**
 * PictureCardReadNotes: the two notes the Read page added to the picture cards (S1-E11-94): a few
 * moods side by side, and the time the reader turns dark by itself. They are pictures made of real
 * words: nothing in them can be pressed.
 * Who shows it: PictureCardNote. What it calls: ActionIcon.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';

import { noteClass, type NoteProps } from './pictureCardNoteStyles';

/** Short words side by side, each on its own small sheet. */
export function TagsNote({ items }: NoteProps) {
  return (
    <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
      {items.map((item) => (
        <li
          key={item}
          className="rounded-field bg-paper px-3 py-1 type-meta font-semibold text-ink-heading"
        >
          {item}
        </li>
      ))}
    </ul>
  );
}

/** A moon, the time in large figures and what follows it. */
export function ClockNote({ items }: NoteProps) {
  const [time = '', ...rest] = items;
  return (
    <p className={`${noteClass} flex flex-col gap-1`}>
      <ActionIcon name="moon" size={24} aria-hidden="true" />
      <span className="font-heading type-h2">{time}</span>
      <span className="type-meta text-ink-muted">{rest.join(' ')}</span>
    </p>
  );
}
