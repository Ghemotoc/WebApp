/**
 * SeriesAtGlance: the series page's left column (NEWLOOK-5b; board B20 `.srows .left`), the same
 * column as the story page's StoryAtGlance: the numbers as a label and value list (Books,
 * Chapters), then three small links, Share in the link colour and Report and Block in the meta
 * colour.
 *
 * Board B20 also lists Readers and Updates ("4,610", "Fridays"); the database doesn't count a
 * series' readers or keep its chapters' weekday yet, so those two rows wait for the 5b database
 * part (docs/board-fixes.md, "B20 numbers"). Report and Block show to signed-in readers of someone
 * else's series; Report to visitors too, who are asked to sign in by the dialog.
 * Who shows it: PublicSeriesPage. What it calls: SeriesShareButton, ReportButton, BlockDialog.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { BlockDialog } from '@/features/people/components/BlockDialog';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { PublicSeries } from '../api/series';
import { seriesChapterTotal } from '../lib/seriesFacts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesShareButton } from './SeriesShareButton';

/** One row of the list (kit `.dl`): the label in the meta type, the value semibold on the right. */
function GlanceRow({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex justify-between gap-4 border-b border-border py-2">
      <dt className="type-meta text-ink-muted">{label}</dt>
      <dd className="m-0 text-right font-semibold text-ink">{value}</dd>
    </div>
  );
}

/** Block, as a small meta-coloured text button with its dialog. */
function BlockWriterLink({ handle, name }: { handle: string; name: string }) {
  const { t } = useAtlasTranslation();
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <button
        type="button"
        aria-haspopup="dialog"
        onClick={() => setIsOpen(true)}
        className="hit-target type-meta text-ink-muted underline underline-offset-[3px]"
      >
        {t('series.reader.blockWriter')}
        <span className="sr-only"> {name}</span>
      </button>
      <BlockDialog isOpen={isOpen} onClose={() => setIsOpen(false)} handle={handle} />
    </>
  );
}

/**
 * Renders the column.
 *
 * @param props.page - the series page
 * @returns the numbers and the links
 */
export function SeriesAtGlance({ page }: { page: PublicSeries }) {
  const { t } = useAtlasTranslation();
  const { i18n } = useTranslation();
  const { userId } = useSession();
  const whole = new Intl.NumberFormat(i18n.language);
  const writerName = page.writer.penName ?? page.writer.handle;
  return (
    <div className="flex flex-col gap-4">
      {/* A dl has no role a name can sit on, so a named group holds it (axe `dlitem`). */}
      <div role="group" aria-label={t('series.reader.numbersLabel')}>
        <dl className="m-0 grid">
          <GlanceRow
            label={t('series.reader.booksLabel')}
            value={whole.format(page.books.length)}
          />
          <GlanceRow
            label={t('series.reader.chaptersLabel')}
            value={whole.format(seriesChapterTotal(page.books))}
          />
        </dl>
      </div>
      <div className="relative flex flex-wrap items-center gap-4">
        <SeriesShareButton
          seriesSlug={page.series.slug}
          seriesName={page.series.name}
          look="meta"
        />
        {/* A writer doesn't report or block themselves. */}
        {!page.isMine && (
          <ReportButton
            itemType="story_series"
            itemReference={page.series.id}
            itemLabel={page.series.name}
            look="meta"
            visibleLabel={t('series.reader.reportShort')}
            screenReaderEnd={t('series.reader.reportShortEnd')}
          />
        )}
        {!page.isMine && userId !== null && (
          <BlockWriterLink handle={page.writer.handle} name={writerName} />
        )}
      </div>
    </div>
  );
}
