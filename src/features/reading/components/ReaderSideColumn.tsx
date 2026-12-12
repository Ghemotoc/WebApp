/**
 * ReaderSideColumn: the reader's right-hand panel column, "Reading tools" (bundle CALM-5; redrawn
 * to boards B02, B03 and B18 in NEWLOOK-5b, the kit's `.rgrid.open` and `.rgrid.two`).
 *
 * It holds the one open panel: Contents or Characters (the bar's buttons), or the notes on a
 * paragraph (LazyParagraphThread draws them into the slot here). With nothing open the column
 * holds nothing and the reader's CSS doesn't draw it (`.tmc-reader-side` in styles/index.css), so
 * the text keeps its place between the advert rails; with a panel open it takes the right rail's
 * place, 360 px wide, from 1024 px. It stays in view as the reader scrolls (sticky under the
 * chapter bar), so a paragraph's notes open beside the paragraph wherever the reader is: board
 * B03 starts the notes box at the top of the column, which replaces the CALM-9 box that started
 * level with its paragraph.
 * Below 1024 px it isn't drawn: the panels open in the bottom sheet (ChapterReading).
 * Who uses it: ChapterReading, through LazyReaderSideColumn, which passes in the open bar panel.
 * What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';
import type { ReactNode } from 'react';

/** What the column needs. */
export interface ReaderSideColumnProps {
  /** Hands the thread slot's element up, so an open thread can be drawn into it. */
  onThreadSlot: (element: HTMLElement | null) => void;
  /** The open bar panel (Contents or Characters), otherwise nothing. */
  panel: ReactNode;
}

/**
 * Renders the column.
 *
 * @returns the complementary region, empty while nothing is open
 */
export function ReaderSideColumn({ onThreadSlot, panel }: ReaderSideColumnProps) {
  const { t } = useTranslation('reading');
  return (
    <aside
      aria-label={t('reader.tools')}
      data-testid="reader-side-column"
      className="tmc-reader-side flex-col gap-6"
    >
      {panel}
      {/* The open paragraph's notes are drawn here (a portal); empty while none is open. */}
      <div ref={onThreadSlot} data-thread-slot className="empty:hidden" />
    </aside>
  );
}
