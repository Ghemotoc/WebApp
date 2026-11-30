/**
 * PublicSeriesPage: /series/:seriesSlug, the reader's series page (story PREMIUM-2a, board B20).
 *
 * "Read / @writer / The Salt Mine books", "A series by <writer>", the name, a meta line with the
 * books and chapters, Report for anyone but the writer, then "Books, in order". Ratings apply per
 * book: a book above the reader's age is not listed at all and the totals leave it out (the
 * database does this, public_series()). PREMIUM-2d adds Follow the series and Share beside Report,
 * "In every book" and each book's own Start reading, Continue or Read again.
 * Who calls it: src/app/router.tsx. What it calls: usePublicSeries → public_series(),
 * FollowButton (follow_series()), SeriesShareButton, ReportButton, SeriesInEveryBook and
 * PublicSeriesBook.
 */
import { Link, useParams } from 'react-router';

import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { FollowButton } from '@/features/people/components/FollowButton';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { PublicSeries } from '../api/series';
import { usePublicSeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PublicSeriesBook } from './PublicSeriesBook';
import { SeriesInEveryBook } from './SeriesInEveryBook';
import { SeriesShareButton } from './SeriesShareButton';

/** The header: breadcrumb, "A series by", the name, the totals and Report. */
function PublicSeriesHeader({ page }: { page: PublicSeries }) {
  const { t } = useAtlasTranslation();
  const writerName = page.writer.penName ?? page.writer.handle;
  const chapterTotal = page.books.reduce((total, book) => total + book.chapterCount, 0);
  return (
    <header className="flex flex-col gap-4">
      <Breadcrumb
        label={t('breadcrumb.label')}
        steps={[
          { label: t('series.reader.read'), to: '/discover' },
          { label: page.writer.handle, to: `/u/${page.writer.handle}` },
          { label: page.series.name },
        ]}
      />
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t('series.reader.by')}{' '}
        <Link to={`/u/${page.writer.handle}`} className="underline">
          {writerName}
        </Link>
      </p>
      <h1 className="m-0 type-title break-words text-ink-heading lg:type-display">
        {page.series.name}
      </h1>
      <MetaLine
        facts={[
          { text: t('series.reader.books', { count: page.books.length }) },
          { text: t('series.chapters', { count: chapterTotal }) },
        ]}
      />
      <div className="flex flex-wrap items-start gap-3">
        {/* A writer doesn't follow or report their own series. */}
        {!page.isMine && (
          <FollowButton
            target={{ kind: 'series', slug: page.series.slug }}
            targetLabel={page.series.name}
          />
        )}
        <SeriesShareButton seriesSlug={page.series.slug} seriesName={page.series.name} />
        {!page.isMine && (
          <ReportButton
            itemType="story_series"
            itemReference={page.series.id}
            itemLabel={page.series.name}
          />
        )}
      </div>
    </header>
  );
}

/**
 * Renders the page.
 *
 * @returns the series page, a wait or a plain message
 */
export function PublicSeriesPage() {
  const { t } = useAtlasTranslation();
  const { seriesSlug = '' } = useParams();
  const { page, loadFailed } = usePublicSeries(seriesSlug);
  return (
    <PageContainer className="tmc-rise flex flex-col gap-12 pt-8 pb-16">
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {page === null && <Notice tone="info">{t('series.reader.notFound')}</Notice>}
      {page !== undefined && page !== null && (
        <>
          <title>{page.series.name}</title>
          <PublicSeriesHeader page={page} />
          <section aria-labelledby="public-series-books" className="flex max-w-3xl flex-col gap-6">
            <h2 id="public-series-books" className="m-0 type-heading text-ink-heading">
              {t('series.reader.booksHeading')}
            </h2>
            <ol className="m-0 flex list-none flex-col gap-6 p-0">
              {page.books.map((book, index) => (
                <PublicSeriesBook
                  key={book.storyId}
                  book={book}
                  writerName={page.writer.penName ?? page.writer.handle}
                  isMain={index === 0}
                />
              ))}
            </ol>
          </section>
          <SeriesInEveryBook inEveryBook={page.inEveryBook} />
        </>
      )}
    </PageContainer>
  );
}
