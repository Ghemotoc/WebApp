/**
 * ClassicContentsList: the story page's contents for a classic collection we only partly have
 * (board B21-ClassicMissing; Robert, 1 Dec 2026, approved 3 Dec 2026; redrawn to the new look's
 * `.chl` rows in NEWLOOK-5a).
 *
 * In place of the usual chapter list: the heading "Parts", "43 of 495 parts are in the library.
 * The others are listed in their place, greyed out.", the switch "Show missing parts" (on by
 * default), then every part in the work's order, each with its number in the whole work. A part
 * in the library is a link to the reader with, on the right, a tick once read, how far in for the
 * part the reader stopped in (on the hero fill, kit `.cur`) or its minutes to read; a missing
 * part is greyed out and opens nothing; three or more missing parts in a row fold into one row
 * with "Show N". The list loads 60 parts at a time ("Parts 1 to 60 of 495", "Show the next 60");
 * with the switch off it ends with "452 missing parts hidden." "Why some are missing" sits in the
 * side column (MissingPartsBox).
 * Who uses it: StoryPage, for a classic with missing parts. What it calls: useMissingContents,
 * useStoryLibraryState (the reader's place) and MissingPartRows.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { StoryPlace } from '@/features/library/api/library';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';

import type { MissingPart } from '../api/missingParts';
import type { StoryPageChapter } from '../api/storyPage';
import { useMissingContents, type MissingContents } from '../hooks/useMissingContents';
import {
  chapterNumberClass,
  chapterRightClass,
  chapterRowClass,
  currentChapterRowClass,
} from '../lib/chapterRowClasses';
import { partsPerLoad, type ContentsEntry } from '../lib/missingParts';

import { MissingPartRow, MissingPartsSwitch, MissingRunRow } from './MissingPartRows';

/** What the list needs. */
export interface ClassicContentsListProps {
  /** The story's chapters, as the story page has them. */
  chapters: StoryPageChapter[];
  storySlug: string;
  missing: MissingPart[];
}

/** How many words a reader reads in a minute, for the "3 min" on an unread part. */
const wordsPerMinute = 200;

/** A chapter's position in the story: its number among the chapters shown. */
const positionOf = (chapter: StoryPageChapter) => chapter.number;

/** Where a part stands for the reader: read, the one they stopped in, or not read yet. */
type PartState = 'read' | 'place' | 'unread';

/**
 * Works out a part's state from the reader's place: every part before it is read.
 *
 * @param chapter - the part
 * @param place - the reader's place, or null
 * @param placeNumber - the position of the part the place is in, or null
 * @returns the state
 */
function partStateOf(
  chapter: StoryPageChapter,
  place: StoryPlace | null,
  placeNumber: number | null,
): PartState {
  if (place === null || placeNumber === null) return 'unread';
  if (chapter.code === place.chapterCode) return 'place';
  return chapter.number < placeNumber ? 'read' : 'unread';
}

/** The right-hand part of a row: a tick, the percentage or the minutes (kit `.chl .r`). */
function PartRowEnd(props: { chapter: StoryPageChapter; state: PartState; percent: number }) {
  const { t } = useTranslation('reading');
  const { chapter, state, percent } = props;
  if (state === 'read') {
    return (
      <span className={chapterRightClass}>
        <CheckIcon size={16} aria-hidden="true" />
        <span className="sr-only">{t('storyPage.chapterRead')}</span>
      </span>
    );
  }
  if (state === 'place') {
    return (
      <span className={chapterRightClass}>
        {t('storyPage.placePercent', { percent })}
        <span className="sr-only">{t('missingParts.reading')}</span>
      </span>
    );
  }
  // An unread part says how long it takes; a part with no word count says nothing.
  if (chapter.wordCount === null || chapter.wordCount === 0) return null;
  const minutes = Math.max(1, Math.round(chapter.wordCount / wordsPerMinute));
  return <span className={chapterRightClass}>{t('missingParts.minutes', { count: minutes })}</span>;
}

/** One part in the library: its number, a link to the reader and what the reader needs to know. */
function PartRow(props: {
  chapter: StoryPageChapter;
  partNumber: number;
  storySlug: string;
  state: PartState;
  percent: number;
}) {
  const { t } = useTranslation('reading');
  const { chapter, partNumber, storySlug, state, percent } = props;
  return (
    <li className={state === 'place' ? currentChapterRowClass : chapterRowClass}>
      <span className={chapterNumberClass}>{partNumber}</span>
      <Link
        to={`/s/${storySlug}/${chapter.code}${state === 'place' ? '#resume' : ''}`}
        className="min-w-0 flex-1 break-words text-inherit no-underline hover:underline"
      >
        {chapter.title === '' ? t('storyPage.untitledChapter') : chapter.title}
      </Link>
      <PartRowEnd chapter={chapter} state={state} percent={percent} />
    </li>
  );
}

/** What one row of the list needs to know about the reader. */
interface ReaderPlace {
  place: StoryPlace | null;
  placeNumber: number | null;
}

/** One row of the list: a part we have, a missing part or a folded run. */
function ContentsRow(props: {
  row: ContentsEntry<StoryPageChapter>;
  storySlug: string;
  reader: ReaderPlace;
  openRun: (key: string) => void;
}) {
  const { row, reader } = props;
  if (row.type === 'chapter') {
    const state = partStateOf(row.chapter, reader.place, reader.placeNumber);
    return (
      <PartRow
        chapter={row.chapter}
        partNumber={row.partNumber}
        storySlug={props.storySlug}
        state={state}
        percent={reader.place?.percent ?? 0}
      />
    );
  }
  if (row.type === 'missing') {
    return <MissingPartRow title={row.title} partNumber={row.partNumber} />;
  }
  return <MissingRunRow titles={row.titles} onOpen={() => props.openRun(row.key)} />;
}

/** The line under the list: the range and "Show the next 60", or how many are hidden. */
function ContentsFooter(props: {
  contents: MissingContents<StoryPageChapter>;
  missingCount: number;
}) {
  const { t } = useTranslation('reading');
  const { contents, missingCount } = props;
  return (
    <div className="mt-3 flex flex-wrap items-center justify-between gap-4">
      <p className="m-0 type-meta text-ink-muted">
        {contents.isShowingMissing
          ? t('missingParts.listRange', { shown: contents.partsShown, count: contents.partCount })
          : t('missingParts.hiddenCount', { count: missingCount })}
      </p>
      {contents.hasMore && (
        <button
          type="button"
          onClick={contents.showNext}
          className={buttonClassName({ variant: 'secondary', size: 'sm' })}
        >
          {t('missingParts.showNext', { count: partsPerLoad })}
        </button>
      )}
    </div>
  );
}

/**
 * Renders the list.
 *
 * @returns the section
 */
export function ClassicContentsList({ chapters, storySlug, missing }: ClassicContentsListProps) {
  const { t } = useTranslation('reading');
  // Step 1: only published parts open in the reader; the classics account has nothing else.
  const readable = chapters.filter((chapter) => chapter.status === 'published');
  const contents = useMissingContents(readable, positionOf, missing);
  // Step 2: the reader's place says which parts are read and which one they are in.
  const { state } = useStoryLibraryState(storySlug);
  const place = state?.place ?? null;
  const placeChapter = readable.find((chapter) => chapter.code === place?.chapterCode);
  const reader = { place, placeNumber: placeChapter?.number ?? null };
  const workSize = readable.length + missing.length;
  return (
    <section aria-labelledby="classic-contents-heading" className="flex flex-col">
      <h2 id="classic-contents-heading" className="m-0 mb-1 type-h2 text-ink-heading">
        {t('missingParts.heading')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">
        {t('missingParts.summary', { have: readable.length, count: workSize })}
      </p>
      <MissingPartsSwitch isOn={contents.isShowingMissing} onToggle={contents.toggleMissing} />
      <ol className="m-0 flex list-none flex-col p-0">
        {contents.rows.map((row) => (
          <ContentsRow
            key={row.type === 'chapter' ? row.chapter.code : row.key}
            row={row}
            storySlug={storySlug}
            reader={reader}
            openRun={contents.openRun}
          />
        ))}
      </ol>
      <ContentsFooter contents={contents} missingCount={missing.length} />
    </section>
  );
}
