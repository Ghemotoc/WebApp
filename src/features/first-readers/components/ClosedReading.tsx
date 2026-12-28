/**
 * ClosedReading: what is left of a shared chapter once it closed (story S1-E3-24): that it can't
 * be opened here any more, never why, a link when it is published now, the reader's own answers,
 * and Report and Block.
 *
 * Who shows it: FirstReadingPage. What it calls: OwnAnswers and ReportOrBlock.
 */
import { useEffect, useRef } from 'react';
import { Link } from 'react-router';

import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReading } from '../api/firstReading';
import type { FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

import { OwnAnswers } from './OwnAnswers';
import { ReportOrBlock } from './ReportOrBlock';

/** What the closed page needs. */
export interface ClosedReadingProps {
  item: FirstReading;
  state: FirstReadingState;
  unit: ChapterUnit;
  /** True when it closed while the reader had it open, so the focus follows. */
  hasJustClosed: boolean;
}

/**
 * Renders the page.
 *
 * @returns the heading, the line, the link, the answers and the two buttons
 */
export function ClosedReading({ item, state, unit, hasJustClosed }: ClosedReadingProps) {
  const { t } = useFirstReadingTranslation();
  const headingRef = useRef<HTMLHeadingElement>(null);
  useEffect(() => {
    if (hasJustClosed) headingRef.current?.focus();
  }, [hasJustClosed]);
  const { published } = item;
  return (
    <div className="flex max-w-[640px] flex-col gap-8">
      <div className="flex flex-col gap-3">
        <h1 ref={headingRef} tabIndex={-1} className="page-title">
          {t('closed.heading', unitContext(unit))}
        </h1>
        <p className="m-0 type-body text-ink">{t('closed.line')}</p>
        {published !== null && (
          <Link
            to={`/s/${published.storySlug}/${published.chapterCode}`}
            className="w-fit text-link underline"
          >
            {t('closed.readPublished')}
          </Link>
        )}
        {item.reportCopyId !== null && (
          <p className="m-0 type-meta text-ink-muted">{t('closed.canReport')}</p>
        )}
      </div>
      <OwnAnswers item={item} state={state} />
      <ReportOrBlock
        writer={item.writer}
        copyId={item.reportCopyId}
        unit={unit}
        onReportClosed={() => void state.refresh()}
      />
    </div>
  );
}
