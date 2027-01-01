/**
 * PictureCardPlanNotes: the three notes the Story Atlas page added to the picture cards
 * (S1-E11-97): a name that became a link, a search with its results, and the books of a series.
 * They are pictures made of real words: nothing in them can be pressed, so nothing is a link.
 * Who shows it: PictureCardNote. What it calls: DrawnCover and splitNameMarks.
 */
import { DrawnCover, type DrawnCoverProps } from '@/components/covers/DrawnCover';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { splitNameMarks } from '../../lib/pictureCardLines';

import { noteClass, type NoteProps } from './pictureCardNoteStyles';

/** The looks the books of a series take in turn: never the strong blue, which the
    landing pages don't use (S1-E20-17). */
const firstBookLook: DrawnCoverProps['choice'] = {
  design: 'violet',
  background: 'violet',
  accent: 'yellow',
};
const bookLooks = [
  firstBookLook,
  { ...firstBookLook, background: 'green' as const },
  { ...firstBookLook, background: 'turquoise' as const },
];

/** A sentence whose [[Name]] shows as the planner's link does, and how it was typed. */
export function LinkNote({ items }: NoteProps) {
  const [sentence = '', ...rest] = items;
  return (
    <p className={`${noteClass} flex flex-col gap-1 wrap-anywhere`}>
      <span className="font-semibold">
        {splitNameMarks(sentence).map((piece, place) =>
          piece.isName ? (
            <span key={place} className="text-accent underline underline-offset-4">
              {piece.words}
            </span>
          ) : (
            piece.words
          ),
        )}
      </span>
      <span className="type-meta text-ink-muted">{rest.join(' ')}</span>
    </p>
  );
}

/** What was typed beside a magnifying glass, then each result in bold with its place under it. */
export function SearchNote({ items }: NoteProps) {
  const [typed = '', ...rest] = items;
  // Every two items are one result: its name and where it is.
  const results = rest.filter((_, place) => place % 2 === 0);
  return (
    <div className={`${noteClass} flex flex-col gap-3 wrap-anywhere`}>
      <p className="m-0 flex items-center gap-2 border-b border-hairline pb-3 font-normal">
        <ActionIcon name="search" size={20} />
        {typed}
      </p>
      {results.map((result, place) => (
        <p key={result} className="m-0 flex flex-col">
          <span className="font-semibold">{result}</span>
          <span className="type-meta text-ink-muted">{rest[place * 2 + 1]}</span>
        </p>
      ))}
    </div>
  );
}

/** The books of a series side by side, each with the site's own cover. */
export function SeriesNote({ items }: NoteProps) {
  return (
    <ul className="m-0 flex list-none gap-2 p-0 sm:gap-1">
      {items.slice(0, bookLooks.length).map((title, place) => (
        <li key={title} className="w-20 sm:w-16">
          <DrawnCover title={title} choice={bookLooks[place] ?? firstBookLook} size="card" />
        </li>
      ))}
    </ul>
  );
}
