/**
 * FirstReadingBar: the reader's bar over a chapter that isn't published yet (story S1-E3-24, board
 * D21d). It looks like the bar over a published chapter (reading/components/ChapterBar.tsx, board
 * B02), with "‹ Inbox" in place of the story, because the story page may not be open to this
 * reader, and without Contents.
 *
 * Who shows it: SharedChapterReading. What it calls: ReadingSettingsControl, ReadingSettingsBar
 * and ReportButton.
 */
import { lazy, Suspense, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { usePageOwnsEveryHeader } from '@/app/shell/pageHeaderContext';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useInboxTranslation } from '@/features/inbox/registerInboxTranslations';
import {
  ReadingSettingsControl,
  readingSettingsPanelId,
} from '@/features/reading/components/ReadingSettingsControl';
import type { useReadingLook } from '@/features/reading/hooks/useReadingLook';
import { minutesLeft } from '@/features/reading/lib/readingTimeLeft';
import { wordCountText } from '@/features/reading/lib/storyWords';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { chapterHeading, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';

import type { FirstReading, SharedCopy } from '../api/firstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/** Aa's settings, fetched on the first press, as in the reader. */
const ReadingSettingsBar = lazy(async () => {
  const module = await import('@/features/reading/components/ReadingSettingsBar');
  return { default: module.ReadingSettingsBar };
});

/** How many words a minute the minutes left count with, as for published chapters. */
const wordsPerMinute = 200;

/** What the bar needs. */
export interface FirstReadingBarProps {
  item: FirstReading;
  copy: SharedCopy;
  unit: ChapterUnit;
  /** How far through the chapter the reader is, 0 to 100. */
  progress: number;
  look: ReturnType<typeof useReadingLook>;
}

/** "Chapter 3 · 2,480 words · 12 min left", as in the reader's bar. */
function useMetaLine({ copy, unit, progress, look }: FirstReadingBarProps): string {
  const { t, i18n } = useTranslation('reading');
  const parts = [
    chapterHeading(t, copy.place, unit),
    wordCountText(t, copy.wordCount, i18n.language),
  ];
  const minutesToRead = Math.max(1, Math.ceil(copy.wordCount / wordsPerMinute));
  const minutes = look.timeLeft === 'bar' ? minutesLeft(minutesToRead, progress) : null;
  if (minutes !== null) parts.push(t('reader.minutesLeft', { count: minutes }));
  return parts.join(' · ');
}

/**
 * Renders the bar.
 *
 * @returns the band with its progress line and, while open, the reading settings
 */
export function FirstReadingBar(props: FirstReadingBarProps) {
  const { item, copy, look } = props;
  const reading = useTranslation('reading');
  const inbox = useInboxTranslation();
  const { t } = useFirstReadingTranslation();
  const [isSettingsOpen, setIsSettingsOpen] = useState(false);
  const metaLine = useMetaLine(props);
  // One bar while reading, as over a published chapter (board B02).
  usePageOwnsEveryHeader();
  return (
    <div className="tmc-chapter-bar sticky z-20 -mt-3 lg:-mt-6">
      <nav
        aria-label={reading.t('reader.chapterBar')}
        className="flex min-h-16 flex-wrap items-center gap-2 bg-hero px-4 py-2 md:h-16 md:flex-nowrap md:gap-4 md:px-12 md:py-0"
      >
        <Link
          to="/inbox"
          aria-label={inbox.t('panel.back')}
          className={buttonClassName({ variant: 'secondary', size: 'md' }, 'shrink-0 gap-1')}
        >
          <span aria-hidden="true">‹</span>
          {inbox.t('title')}
        </Link>
        <span aria-hidden="true" className="grow md:hidden" />
        <p className="order-last m-0 max-w-none min-w-0 basis-full truncate text-ink md:order-none md:flex-1 md:basis-auto md:text-center">
          <span {...languageAttributes(copy.languageCode)} className="font-semibold">
            {item.storyTitle}
          </span>{' '}
          <span className="type-meta text-ink-muted">· {metaLine}</span>
        </p>
        <ReadingSettingsControl
          isOpen={isSettingsOpen}
          onToggle={() => setIsSettingsOpen((isOpen) => !isOpen)}
        />
        <ReportButton
          look="quiet"
          itemType="shared_draft"
          itemReference={copy.id}
          itemLabel={t('reading.reportLabel', {
            name: item.writer.displayName,
            ...unitContext(props.unit),
          })}
        />
      </nav>
      {/* For the eye only: the minutes left say it in words. */}
      <div aria-hidden="true" className="h-1 bg-border">
        <div className="h-1 bg-link" style={{ width: `${props.progress}%` }} />
      </div>
      {isSettingsOpen && (
        <Suspense fallback={<div id={readingSettingsPanelId} hidden />}>
          <ReadingSettingsBar
            deviceSize={look.deviceSize}
            chapterCode={copy.id}
            onClose={() => setIsSettingsOpen(false)}
          />
        </Suspense>
      )}
    </div>
  );
}
