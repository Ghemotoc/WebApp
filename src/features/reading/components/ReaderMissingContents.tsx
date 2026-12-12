/**
 * ReaderMissingContents: the reader's Contents for a classic collection we only partly have
 * (board B22-ReaderContents; Robert, 1 Dec 2026, approved 3 Dec 2026).
 *
 * "43 of 495 parts are in the library.", the switch "Show missing parts" (on by default), then the
 * parts in the work's order: each part in the library a link (the one being read marked with
 * aria-current and "You are here"), each missing one greyed out and opening nothing, three or more
 * in a row folded into one row with "Show N". 60 parts load at a time, with "Show the next 60".
 * The list shows whole in the panel column and scrolls inside the bottom sheet, like the plain list.
 * Who uses it: ChapterContentsPlace. What it calls: useMissingContents and MissingPartRows.
 */
import type { RefObject } from 'react';
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';

import type { MissingPart } from '../api/missingParts';
import type { StoryPageChapter } from '../api/storyPage';
import { useMissingContents } from '../hooks/useMissingContents';
import { partsPerLoad } from '../lib/missingParts';

import { ContentsRow, type ContentsRowReader } from './ChapterContentsPlace';
import { MissingPartRow, MissingPartsSwitch, MissingRunRow } from './MissingPartRows';

/** What the list needs. */
interface ReaderMissingContentsProps {
  /** The scrolling list, so the current part opens in its middle. */
  listRef: RefObject<HTMLOListElement | null>;
  /** The chapters a reader can open, in order. */
  chapters: StoryPageChapter[];
  missing: MissingPart[];
  storySlug: string;
  currentCode: string;
  /** The reader's place and each chapter's state, for the ticks and the percentage. */
  reader: ContentsRowReader;
  /** The list's classes: whole in the panel column, scrolling in the sheet. */
  listClassName: string;
}

/** A chapter's position in the story: its number among the chapters shown. */
const positionOf = (chapter: StoryPageChapter) => chapter.number;

/**
 * The line under the list: "Parts 1 to 60 of 495" and "Show the next 60" while there are more.
 *
 * @returns the row
 */
function MissingContentsFooter(props: {
  partsShown: number;
  partCount: number;
  hasMore: boolean;
  onShowNext: () => void;
}) {
  const { t } = useTranslation('reading');
  return (
    <div className="flex flex-wrap items-center gap-4">
      <p className="m-0 type-meta text-ink-muted">
        {t('missingParts.listRange', { shown: props.partsShown, count: props.partCount })}
      </p>
      {props.hasMore && (
        <button
          type="button"
          onClick={props.onShowNext}
          className={buttonClassName({ variant: 'secondary', size: 'sm' })}
        >
          {t('missingParts.showNext', { count: partsPerLoad })}
        </button>
      )}
    </div>
  );
}

/**
 * Renders the summary, the switch and the list.
 *
 * @returns the contents
 */
export function ReaderMissingContents({
  listRef,
  chapters,
  missing,
  storySlug,
  currentCode,
  reader,
  listClassName,
}: ReaderMissingContentsProps) {
  const { t } = useTranslation('reading');
  const contents = useMissingContents(chapters, positionOf, missing);
  const workSize = chapters.length + missing.length;
  return (
    <>
      <p className="m-0 type-meta text-ink-muted">
        {t('missingParts.readerSummary', { have: chapters.length, count: workSize })}
      </p>
      <MissingPartsSwitch isOn={contents.isShowingMissing} onToggle={contents.toggleMissing} />
      <ol ref={listRef} className={listClassName}>
        {contents.rows.map((row) => {
          // Step 1: a part in the library, as in the plain list.
          if (row.type === 'chapter') {
            return (
              <ContentsRow
                key={row.chapter.code}
                chapter={row.chapter}
                storySlug={storySlug}
                isCurrent={row.chapter.code === currentCode}
                reader={reader}
                number={row.partNumber}
              />
            );
          }
          // Step 2: a missing part, or a folded run of them.
          if (row.type === 'missing') {
            return <MissingPartRow key={row.key} title={row.title} partNumber={row.partNumber} />;
          }
          return (
            <MissingRunRow
              key={row.key}
              titles={row.titles}
              onOpen={() => contents.openRun(row.key)}
            />
          );
        })}
      </ol>
      <MissingContentsFooter
        partsShown={contents.partsShown}
        partCount={contents.partCount}
        hasMore={contents.hasMore}
        onShowNext={contents.showNext}
      />
    </>
  );
}
