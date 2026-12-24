/**
 * PictureCardNote: the small note beside a picture card's words, one drawing for each picture kind
 * (S1-E11-92; S1-E11-93 made it a file of its own and added the cover, the message, the devices
 * and the byline). Every word in it comes from the card's line in the CMS.
 * Who shows it: PictureCardsBlock. What it calls: DrawnCover (the site's own story cover),
 * DeviceIcon and ActionIcon; the Story Atlas page's notes are in PictureCardPlanNotes (S1-E11-97),
 * the Read and Together pages' in PictureCardReadNotes (S1-E11-94, S1-E11-95).
 */
import { DrawnCover } from '@/components/covers/DrawnCover';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { DeviceIcon, type DeviceName } from '@/components/icons/DeviceIcon';

import type { PictureCard } from '../../lib/pictureCardLines';

import { noteClass, type NoteProps } from './pictureCardNoteStyles';
import { LinkNote, SearchNote, SeriesNote } from './PictureCardPlanNotes';
import { ClockNote, FlagNote, LockNote, TagsNote } from './PictureCardReadNotes';

/** The devices in the order a card's items name them. */
const devices: readonly DeviceName[] = ['phone', 'tablet', 'laptop'];

/** A stage direction, in italics as the reader draws it. */
function DirectionNote({ items }: NoteProps) {
  return <p className={`${noteClass} font-story font-normal italic`}>{items.join(' ')}</p>;
}

/** A story's cover, drawn by the same component as every cover on the site. */
function CoverNote({ items }: NoteProps) {
  return (
    <div className="w-[130px] sm:mx-auto">
      <DrawnCover
        title={items[0] ?? ''}
        choice={{ design: 'violet', background: 'violet', accent: 'yellow' }}
        size="card"
      />
    </div>
  );
}

/** A notification: what happened in bold, the story's name under it. */
function MessageNote({ items }: NoteProps) {
  const [title = '', ...rest] = items;
  return (
    <p className={`${noteClass} flex flex-col gap-1 wrap-anywhere`}>
      <span className="font-semibold">{title}</span>
      <span className="type-meta text-ink-muted">{rest.join(' ')}</span>
    </p>
  );
}

/** The same words on a phone, a tablet and a laptop, one row each. */
function DevicesNote({ items }: NoteProps) {
  return (
    <ul className="m-0 flex list-none flex-col gap-2 p-0">
      {items.slice(0, devices.length).map((item, place) => (
        <li
          key={devices[place]}
          className="flex min-h-11 items-center gap-3 rounded-field bg-paper px-4 type-label font-semibold text-ink-heading"
        >
          <DeviceIcon name={devices[place] ?? 'phone'} />
          {item}
        </li>
      ))}
    </ul>
  );
}

/** Who wrote it: a small line, then the name set large. */
function BylineNote({ items }: NoteProps) {
  const [line = '', ...rest] = items;
  return (
    <p className={`${noteClass} flex flex-col gap-1 wrap-anywhere`}>
      <span className="font-semibold">{line}</span>
      <span className="type-heading">{rest.join(' ')}</span>
    </p>
  );
}

/** A list; in "pick" the first item is what was typed, the rest are the names offered. */
function ListNote({ items, hasTyped }: NoteProps & { hasTyped: boolean }) {
  return (
    <ul className={`${noteClass} flex list-none flex-col gap-3 wrap-anywhere`}>
      {items.map((item, place) => (
        <li
          key={`${String(place)}-${item}`}
          className={hasTyped && place === 0 ? 'font-normal' : 'font-semibold'}
        >
          {item}
        </li>
      ))}
    </ul>
  );
}

/** A list with a tick before each item (S1-E11-99). */
function ChecksNote({ items }: NoteProps) {
  return (
    <ul className={`${noteClass} flex list-none flex-col gap-3 wrap-anywhere`}>
      {items.map((item, place) => (
        <li key={`${String(place)}-${item}`} className="flex items-start gap-3 font-semibold">
          {/* text-accent, not text-link: on a tinted card links take the ink colour. */}
          <span className="shrink-0 text-accent">
            <ActionIcon name="check" size={20} aria-hidden="true" />
          </span>
          {item}
        </li>
      ))}
    </ul>
  );
}

/** The kinds with a drawing of their own; the others are lists. */
const notes = {
  checks: ChecksNote,
  direction: DirectionNote,
  cover: CoverNote,
  message: MessageNote,
  devices: DevicesNote,
  byline: BylineNote,
  link: LinkNote,
  search: SearchNote,
  series: SeriesNote,
  tags: TagsNote,
  clock: ClockNote,
  lock: LockNote,
  flag: FlagNote,
};

/**
 * Renders the note.
 *
 * @param props.card - the card
 * @returns the note, or null for a card without items
 */
export function PictureCardNote({ card }: { card: PictureCard }) {
  if (card.items.length === 0) return null;
  if (card.picture === 'list' || card.picture === 'pick') {
    return <ListNote items={card.items} hasTyped={card.picture === 'pick'} />;
  }
  const Note = notes[card.picture];
  return <Note items={card.items} />;
}
