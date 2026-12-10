/**
 * TimelineRow: one line of the storyline's timeline (story S1-E17-20; redrawn by user stories
 * bundle 6, story 6.10, and by the new look, board E29, NEWLOOK-8b).
 *
 * The board's .tlrow: the date hanging on the left, right-aligned, in the reading face as the
 * writer wrote it ("October", "1974") over the number it sorts by ("sort 2026.76"); then a thread
 * down the list with a dot on it (a filled dot for a chapter, a ring for an event); then the kind
 * as a word ("Event" or "Chapter", so nothing rests on the shape alone; WCAG 1.4.1), the title and
 * one meta line; and at the end whatever the row holds (its "…" More menu).
 * The thread is the row's ::before line, so it runs unbroken from the first dot to the last; the
 * first row starts it at its dot and the last row ends it there.
 * Who uses it: TimelineChapterItem and TimelineEventItem. What it calls: nothing.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the row needs. */
export interface TimelineRowProps {
  /** The kind, said in words on the row's first line and drawn as a dot or a ring. */
  kind: 'event' | 'chapter';
  /** The date as the writer wrote it ("Spring 2055"); may be empty. */
  date: string;
  /** The number that places it on the timeline. */
  sortValue: number | null;
  /** The title, the meta line and, while editing, the fields. */
  children: ReactNode;
  /** What sits at the end of the row, such as the More menu. */
  end?: ReactNode;
}

/**
 * The row's grid and its thread. The date column is 96 px on a phone and 150 px from 640 px (the
 * board's); the thread sits in the middle of the 24 px dot column after a 16 px gap, so its left
 * edge is the date column + 16 + 11 px.
 */
const rowClasses = cn(
  'relative grid grid-cols-[96px_24px_minmax(0,1fr)_auto] items-start gap-x-4 py-3',
  'sm:grid-cols-[150px_24px_minmax(0,1fr)_auto]',
  "before:absolute before:top-0 before:bottom-0 before:left-[123px] before:w-0.5 before:bg-border before:content-['']",
  'sm:before:left-[177px] first:before:top-5 last:before:bottom-auto last:before:h-5',
);

/** The dot on the thread: filled for a chapter, a ring for an event, with the paper around it. */
function TimelineDot({ kind }: { kind: TimelineRowProps['kind'] }) {
  return (
    <span
      aria-hidden="true"
      className={cn(
        'relative top-1.5 left-1 z-10 block size-4 rounded-full ring-4 ring-editor-paper',
        kind === 'chapter'
          ? 'bg-(--quiet-pressed-bg)'
          : 'border-[3px] border-(--quiet-pressed-bg) bg-editor-paper',
      )}
    />
  );
}

/** The date as written over its sort value, right-aligned against the thread. */
function TimelineDate({ date, sortValue }: Pick<TimelineRowProps, 'date' | 'sortValue'>) {
  const { t, i18n } = useAtlasTranslation();
  // The number in the reader's own format, without rounding what the writer typed.
  const sortText =
    sortValue === null
      ? null
      : new Intl.NumberFormat(i18n.language, {
          maximumFractionDigits: 6,
          useGrouping: false,
        }).format(sortValue);
  return (
    <p className="m-0 flex min-w-0 flex-col text-right break-words">
      {date !== '' && (
        <b className="font-heading type-subheading font-semibold text-ink-heading">{date}</b>
      )}
      {sortText !== null && (
        <span className="type-meta text-ink-muted">
          {t('storyline.timeline.sortLine', { value: sortText })}
        </span>
      )}
    </p>
  );
}

/**
 * Renders the row as a list item.
 *
 * @returns the <li> with the date, the dot on the thread, the text and the end
 */
export function TimelineRow({ kind, date, sortValue, children, end }: TimelineRowProps) {
  const { t } = useAtlasTranslation();
  return (
    <li data-testid="atlas-timeline-item" className={rowClasses}>
      <TimelineDate date={date} sortValue={sortValue} />
      <TimelineDot kind={kind} />
      <div className="flex min-w-0 flex-col">
        <p className="m-0 type-meta font-semibold text-ink-heading">
          {t(`storyline.timeline.${kind}`)}
        </p>
        {children}
      </div>
      {end ?? <span />}
    </li>
  );
}
