/**
 * ShelfRow: the scrolling line of covers inside a Shelf, without its heading (story S1-E1-03;
 * a file of its own since S1-E11-121, so a row that isn't a page section can use it too).
 *
 * The rules of the row are in Shelf.tsx.
 * Who uses it: Shelf, and MorePromptStories (the row under this week's prompt on /prompts).
 */
import type { ReactNode, RefObject } from 'react';
import { useTranslation } from 'react-i18next';

import type { ShelfItem } from './Shelf';
import { coversInViewClasses, rowGridClasses, sixCoversInViewClasses } from './shelfRowStyles';

/** The scrolling region around the list: no scroll bar, snapping to covers, smooth only with motion. */
const regionClasses =
  'overflow-x-auto overscroll-x-contain tmc-noscroll snap-x snap-mandatory motion-safe:scroll-smooth';

/**
 * The scrolling row: a focusable region (so the keyboard can scroll it) holding the list of
 * places, each a snap point, then the View more card when there is one.
 *
 * @returns the region, or the note of an empty row
 */
export function ShelfRow({
  rowRef,
  title,
  items,
  viewMore,
  coversPerRow = 5,
  emptyNote,
}: {
  rowRef: RefObject<HTMLDivElement | null>;
  title: string;
  items: ShelfItem[];
  viewMore?: ReactNode;
  coversPerRow?: 5 | 6;
  emptyNote?: string;
}) {
  const { t } = useTranslation();
  // An empty row is a line of text, not a scrolling region with nothing to scroll.
  if (emptyNote !== undefined && items.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{emptyNote}</p>;
  }
  return (
    <div
      ref={rowRef}
      role="region"
      tabIndex={0}
      aria-label={t('shelf.regionLabel', { title })}
      className={regionClasses}
    >
      <ul
        className={`${coversPerRow === 6 ? sixCoversInViewClasses : coversInViewClasses} ${rowGridClasses}`}
      >
        {/* Each item is "relative", so nothing absolutely positioned inside a card (a
            screen-reader-only label, a badge) can escape the row and widen the page (17 CHECK). */}
        {items.map((item) => (
          <li key={item.key} className="relative min-w-0 snap-start">
            {item.content}
          </li>
        ))}
        {viewMore !== undefined && <li className="relative min-w-0 snap-start">{viewMore}</li>}
      </ul>
    </div>
  );
}
