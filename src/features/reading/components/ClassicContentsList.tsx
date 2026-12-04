/**
 * ClassicContentsList: the story page's contents for a classic collection we only partly have
 * (board B21-ClassicMissing; Robert, 1 Dec 2026, approved 3 Dec 2026).
 *
 * In place of the usual chapter list: the heading "Parts", "43 of 495 parts are in the library.
 * The others are listed in their place, greyed out.", the switch "Show missing parts" (on by
 * default), then every part in the work's order. A part in the library is a link to the reader
 * (marked "Reading" where the reader stopped); a missing part is greyed out and opens nothing;
 * three or more missing parts in a row fold into one row with "Show N". The list loads 60 parts
 * at a time ("Parts 1 to 60 of 495", "Show the next 60"). Under it, "Why some are missing" with a
 * link to Contact us, to tell us about a free edition.
 * Who uses it: StoryPage, for a classic with missing parts. What it calls: useMissingContents,
 * useStoryLibraryState (the reader's place) and MissingPartRows.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';

import type { MissingPart } from '../api/missingParts';
import type { StoryPageChapter } from '../api/storyPage';
import { useMissingContents } from '../hooks/useMissingContents';
import { partsPerLoad, type ContentsEntry } from '../lib/missingParts';

import { MissingPartRow, MissingPartsSwitch, MissingRunRow } from './MissingPartRows';

/** What the list needs. */
export interface ClassicContentsListProps {
  /** The story's chapters, as the story page has them. */
  chapters: StoryPageChapter[];
  storySlug: string;
  missing: MissingPart[];
}

/** A chapter's position in the story: its number among the chapters shown. */
const positionOf = (chapter: StoryPageChapter) => chapter.number;

/** One part in the library: a link to the reader, "Reading" where the reader stopped. */
function PartRow(props: { chapter: StoryPageChapter; storySlug: string; isHere: boolean }) {
  const { t } = useTranslation('reading');
  const { chapter, storySlug, isHere } = props;
  return (
    <li className="flex flex-col gap-1 border-t border-hairline py-3">
      <Link
        to={`/s/${storySlug}/${chapter.code}`}
        className="type-body leading-5 font-semibold break-words text-ink-heading no-underline hover:underline"
      >
        {chapter.title === '' ? t('storyPage.untitledChapter') : chapter.title}
      </Link>
      {isHere && (
        <span className="type-meta font-semibold text-ink">{t('missingParts.reading')}</span>
      )}
    </li>
  );
}

/** One row of the list: a part we have, a missing part or a folded run. */
function ContentsRow(props: {
  row: ContentsEntry<StoryPageChapter>;
  storySlug: string;
  placeCode: string | null;
  openRun: (key: string) => void;
}) {
  const { row } = props;
  if (row.type === 'chapter') {
    const isHere = props.placeCode === row.chapter.code;
    return <PartRow chapter={row.chapter} storySlug={props.storySlug} isHere={isHere} />;
  }
  if (row.type === 'missing') return <MissingPartRow title={row.title} />;
  return <MissingRunRow titles={row.titles} onOpen={() => props.openRun(row.key)} />;
}

/** "Why some are missing" and the link to tell us about a free edition (B21). */
function WhyMissing({ have, count }: { have: number; count: number }) {
  const { t } = useTranslation('reading');
  return (
    <section aria-labelledby="why-missing-heading" className="flex flex-col gap-2">
      <h3 id="why-missing-heading" className="m-0 type-label font-semibold text-ink-heading">
        {t('missingParts.whyHeading')}
      </h3>
      <p className="m-0 type-body text-ink-muted">{t('missingParts.whyText', { have, count })}</p>
      <Link to="/contact" className="type-body text-link underline hover:text-link-hover">
        {t('missingParts.tellUs')}
      </Link>
    </section>
  );
}

/**
 * Renders the list.
 *
 * @returns the section
 */
export function ClassicContentsList({ chapters, storySlug, missing }: ClassicContentsListProps) {
  const { t } = useTranslation('reading');
  // Only published parts open in the reader; the classics account has nothing else.
  const readable = chapters.filter((chapter) => chapter.status === 'published');
  const contents = useMissingContents(readable, positionOf, missing);
  const { state } = useStoryLibraryState(storySlug);
  const placeCode = state?.place?.chapterCode ?? null;
  const workSize = readable.length + missing.length;
  return (
    <section aria-labelledby="classic-contents-heading" className="flex flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="classic-contents-heading" className="m-0 type-heading text-ink-heading">
          {t('missingParts.heading')}
        </h2>
        <p className="m-0 type-body text-ink-muted">
          {t('missingParts.summary', { have: readable.length, count: workSize })}
        </p>
      </div>
      <MissingPartsSwitch isOn={contents.isShowingMissing} onToggle={contents.toggleMissing} />
      <ol className="m-0 flex list-none flex-col p-0">
        {contents.rows.map((row) => (
          <ContentsRow
            key={row.type === 'chapter' ? row.chapter.code : row.key}
            row={row}
            storySlug={storySlug}
            placeCode={placeCode}
            openRun={contents.openRun}
          />
        ))}
      </ol>
      <div className="flex flex-wrap items-center gap-4">
        <p className="m-0 type-meta text-ink-muted">
          {t('missingParts.listRange', { shown: contents.partsShown, count: contents.partCount })}
        </p>
        {contents.hasMore && (
          <button
            type="button"
            onClick={contents.showNext}
            className="button-glass inline-flex min-h-11 items-center rounded-full px-4 type-label font-semibold"
          >
            {t('missingParts.showNext', { count: partsPerLoad })}
          </button>
        )}
      </div>
      <WhyMissing have={readable.length} count={workSize} />
    </section>
  );
}
