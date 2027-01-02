/**
 * SharedChapterReading: a chapter someone shared before it is published, open to read (story
 * S1-E3-24, board D21d): the bar, the line asking not to copy or share it with Stop reading, the
 * text, then the three questions or the answers already sent.
 *
 * It looks like the reader (features/reading), with nothing that counts or remembers: no reads, no
 * saved place, no likes, comments or adverts, and the writer never learns that it was opened
 * (Vera, PRIVACY, 28 Dec 2026).
 * Who shows it: FirstReadingPage. What it calls: FirstReadingBar, ProtectedChapterText, AnswerForm,
 * OwnAnswers and ReportOrBlock.
 */
import { useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { ProtectedChapterText } from '@/features/reading/components/ProtectedChapterText';
import { useReadingLook } from '@/features/reading/hooks/useReadingLook';
import { useReadingProgress } from '@/features/reading/hooks/useReadingProgress';
import { chapterHeading, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

import type { FirstReading, SharedCopy } from '../api/firstReading';
import type { FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

import { AnswerForm } from './AnswerForm';
import { FirstReadingBar } from './FirstReadingBar';
import { OwnAnswers } from './OwnAnswers';
import { ReportOrBlock } from './ReportOrBlock';

/** What the open chapter needs. */
export interface SharedChapterReadingProps {
  item: FirstReading;
  copy: SharedCopy;
  state: FirstReadingState;
  unit: ChapterUnit;
}

/** Laura's line (LEGAL, 28 Dec 2026) and Stop reading, on the lilac box above the chapter. */
function NotPublishedYet({ copy, state, unit }: SharedChapterReadingProps) {
  const { t } = useFirstReadingTranslation();
  const [hasFailed, setHasFailed] = useState(false);

  /** One press: the page then says that the chapter is closed. */
  async function stop() {
    setHasFailed(false);
    if ((await state.run({ kind: 'stop' })) !== null) setHasFailed(true);
  }

  return (
    <div className="mb-8 flex flex-col items-start gap-2 rounded-card bg-tint px-6 py-4">
      <p className="m-0 max-w-none type-body text-ink">
        {t('reading.notice', unitContext(unit))}
        {copy.hasPicturesLeftOut && ` ${t('reading.noPictures')}`}
      </p>
      <Button variant="text" disabled={state.isBusy} onClick={() => void stop()}>
        {t('reading.stop')}
      </Button>
      {hasFailed && <Notice tone="error">{t('problems.failed')}</Notice>}
    </div>
  );
}

/** The chapter's place, title and writer, as over a published chapter. */
function CopyHeader({ item, copy, unit }: Omit<SharedChapterReadingProps, 'state'>) {
  const { t } = useTranslation('reading');
  const place = chapterHeading(t, copy.place, unit);
  return (
    <header className="flex flex-col gap-1 pb-8">
      {copy.title !== '' && <p className="m-0 type-meta text-ink-muted">{place}</p>}
      <h1
        {...(copy.title === '' ? {} : languageAttributes(copy.languageCode))}
        className="m-0 font-story type-title font-semibold break-words text-ink-heading lg:type-display"
      >
        {copy.title === '' ? place : copy.title}
      </h1>
      <p className="m-0 mt-1 type-meta break-words text-ink-muted">
        <cite {...languageAttributes(copy.languageCode)} className="not-italic">
          {item.storyTitle}
        </cite>{' '}
        {t('reader.by')} <bdi>{item.writer.displayName}</bdi>
      </p>
    </header>
  );
}

/**
 * Renders the open chapter.
 *
 * @returns the bar and the page under it
 */
export function SharedChapterReading(props: SharedChapterReadingProps) {
  const { item, copy, state, unit } = props;
  const textRef = useRef<HTMLDivElement>(null);
  const progress = useReadingProgress(textRef, true);
  const look = useReadingLook(copy.id);
  return (
    <>
      <FirstReadingBar
        item={item}
        copy={copy}
        unit={unit}
        progress={progress}
        look={look}
        onReportClosed={() => void state.refresh()}
      />
      <div className={look.page.areaClassName} data-theme={look.page.dataTheme}>
        <div
          className={cn('mx-auto w-full', look.page.className)}
          data-theme={look.page.dataTheme}
          data-reading-font={look.font}
          style={{ ...look.textVariables, maxWidth: `${look.columnWidth}px` }}
        >
          <NotPublishedYet {...props} />
          <article>
            <CopyHeader item={item} copy={copy} unit={unit} />
            <div ref={textRef}>
              <ProtectedChapterText
                markdown={copy.body}
                language={copy.languageCode}
                isPoem={copy.layout === 'poem'}
                isCentredPoem={copy.isCentredPoem}
                hasLineNumbers={copy.hasLineNumbers}
                isPlay={copy.layout === 'play'}
                isScript={copy.layout === 'script'}
                className="tmc-chapter-text--reader"
              />
            </div>
          </article>
          <div className="mt-12 flex flex-col gap-12 border-t border-border pt-8">
            {item.hasAnswered ? (
              <OwnAnswers item={item} state={state} />
            ) : (
              <AnswerForm key={copy.id} item={item} copy={copy} state={state} unit={unit} />
            )}
            <ReportOrBlock
              writer={item.writer}
              copyId={copy.id}
              unit={unit}
              onReportClosed={() => void state.refresh()}
            />
          </div>
        </div>
      </div>
    </>
  );
}
