/**
 * PublicSeriesPage: /series/:seriesSlug, the reader's series page (story PREMIUM-2a; redrawn to
 * board B20 in NEWLOOK-5b, built like the story page B01).
 *
 * The hero band (PublicSeriesHero: two covers, the facts, "A series by inkwolf", the name, the
 * main button with the reader's thread, Follow the series), then the story page's three columns
 * (kit `.srows`): the numbers with Share, Report and Block (SeriesAtGlance); "Books, in order"
 * (PublicSeriesBook); "In every book" (SeriesInEveryBook). Last, "More by inkwolf" across the
 * page's width. Ratings apply per book: a book above the reader's age is not listed at all and the
 * totals leave it out (the database does this, public_series()).
 * The board's 300 × 250 advert under "In every book" waits for the 5b database part, which adds
 * the series page's ad slot (docs/board-fixes.md, "B20 advert").
 * Who calls it: src/app/router.tsx. What it calls: usePublicSeries → public_series(),
 * useSeriesLibraryStates → story_library_state(), and the components above.
 */
import { useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { StorySuggestions } from '@/features/suggestions/components/StorySuggestions';

import type { PublicSeries } from '../api/series';
import { useSeriesLibraryStates } from '../hooks/useSeriesLibraryStates';
import { usePublicSeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PublicSeriesBook } from './PublicSeriesBook';
import { PublicSeriesHero } from './PublicSeriesHero';
import { SeriesAtGlance } from './SeriesAtGlance';
import { SeriesInEveryBook } from './SeriesInEveryBook';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';
import { seriesPageHeadWords } from '@/lib/pageHeadWords';

/** The three columns' widths, the story page's (kit `.srows`). */
const columnGrid =
  'grid gap-8 min-[1024px]:grid-cols-[200px_minmax(0,1fr)] min-[1024px]:gap-10 min-[1200px]:grid-cols-[260px_minmax(0,1fr)_380px] min-[1200px]:gap-12';

/**
 * The page under the hero: the three columns, then "More by".
 *
 * @returns the columns and the shelf
 */
function SeriesBody({ page }: { page: PublicSeries }) {
  const { t } = useAtlasTranslation();
  const states = useSeriesLibraryStates(page.books);
  const lastBook = page.books[page.books.length - 1];
  return (
    <>
      <PublicSeriesHero page={page} states={states} />
      <PageContainer className="pt-8 pb-16">
        {/* 32 + 96 px from 1024 px: room for the covers hanging out of the band (board 128 px). */}
        <div className={`${columnGrid} items-start min-[1024px]:pt-24`}>
          <SeriesAtGlance page={page} />
          <section aria-labelledby="public-series-books" className="grid min-w-0 gap-4">
            <h2 id="public-series-books" className="m-0 type-h2 text-ink-heading">
              {t('series.reader.booksHeading')}
            </h2>
            <ol className="m-0 list-none p-0">
              {page.books.map((book, index) => (
                <PublicSeriesBook key={book.storyId} book={book} state={states[index] ?? null} />
              ))}
            </ol>
          </section>
          <aside className="grid min-w-0 content-start gap-6 min-[1024px]:col-start-2 min-[1200px]:col-start-3">
            <SeriesInEveryBook inEveryBook={page.inEveryBook} />
          </aside>
        </div>
        {/* "More by" the writer, across the page's width (board B20 `.sfull`). */}
        {lastBook !== undefined && (
          <div className="pt-16 min-[1024px]:pt-20">
            <StorySuggestions storySlug={lastBook.slug} isMoreByOnly />
          </div>
        )}
      </PageContainer>
    </>
  );
}

/**
 * The series page's <title>: the same words the server writes into the first HTML
 * (server/series-head.ts, FOOTER-SEO-1), "<series> by <writer> · Read free online" when it fits.
 *
 * @param page - the series as public_series() gives it
 * @param language - the interface language
 * @returns the title
 */
function seriesTitleOf(page: PublicSeries, language: string): string {
  const penName = page.writer.penName?.trim() ?? '';
  return seriesPageHeadWords(language, {
    seriesTitle: page.series.name,
    author: penName !== '' ? penName : `@${page.writer.handle}`,
    bookCount: page.books.length,
  }).title;
}

/**
 * Renders the page.
 *
 * @returns the series page, a wait or a plain message
 */
export function PublicSeriesPage() {
  const { t, i18n } = useAtlasTranslation();
  const { seriesSlug = '' } = useParams();
  const { page, loadFailed } = usePublicSeries(seriesSlug);
  // FOOTER-SEO-1: the footer's summary names the series.
  useFooterPageValues(page ? { seriesTitle: page.series.name } : null);
  if (page !== undefined && page !== null) {
    return (
      <div className="tmc-rise">
        <title>{seriesTitleOf(page, i18n.language)}</title>
        <SeriesBody page={page} />
      </div>
    );
  }
  return (
    <PageContainer className="flex flex-col gap-4 pt-8 pb-16">
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {page === null && <Notice tone="info">{t('series.reader.notFound')}</Notice>}
    </PageContainer>
  );
}
