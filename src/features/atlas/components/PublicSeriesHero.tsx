/**
 * PublicSeriesHero: the series page's hero band (NEWLOOK-5b; board B20 `.shero`), the same band
 * as the story page's (StoryHero): the hero fill, 24 px above and 40 below, three columns from
 * 1200 px (the covers, the words, the actions; 48 px apart, lined up at the bottom). From 1024 px
 * the actions move under the words and the covers hang 96 px below the band into the page; under
 * 1024 px everything stacks.
 * The covers are the first two books', 180 px each, 16 px apart. The words, in the board's order:
 * the fact boxes (genre, state, rating with its "i", "2 books", "24 chapters"), the name in the
 * biggest display style and "A series by inkwolf" under it (S1-E20-21).
 * Who shows it: PublicSeriesPage. What it calls: StoryCoverArt, useGenres, InfoTooltip,
 * seriesFacts and SeriesHeroActions.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { PageContainer } from '@/components/ui/PageContainer';
import type { StoryLibraryState } from '@/features/library/api/library';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { genreName } from '@/features/writing/api/genres';
import { useGenres } from '@/features/writing/hooks/useGenres';

import type { PublicSeries, PublicSeriesBook } from '../api/series';
import {
  seriesChapterTotal,
  seriesGenreSlug,
  seriesRating,
  seriesStatus,
} from '../lib/seriesFacts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesHeroActions } from './SeriesHeroActions';

/** The board draws two covers side by side. */
const COVERS_SHOWN = 2;

/** One fact box: 32 px, the field fill, the box line, Inter 600 13/18 (kit `.fact`). */
const factClassName =
  'inline-flex h-8 items-center gap-2 rounded-field border border-border bg-field px-3 type-meta font-semibold whitespace-nowrap text-ink-heading';

/** One book's cover, 180 px from 1024 px, hanging 96 px below the band. */
function HeroBookCover({ book, writerName }: { book: PublicSeriesBook; writerName: string }) {
  const cover = { ...book, id: book.storyId };
  return (
    <div className="w-[120px] shadow-cover min-[1024px]:-mb-24 min-[1024px]:w-[180px]">
      <StoryCoverArt
        story={{ ...book, writer: { displayName: writerName } }}
        className="w-full"
        drawn={
          <DrawnCover
            title={book.title}
            penName={writerName}
            choice={resolveCoverChoice(cover)}
            size="card"
            isDecorative
            className="w-full"
          />
        }
      />
    </div>
  );
}

/**
 * The genre's name in the interface language, once the genres have loaded.
 *
 * @param slug - the genre's slug, or null
 * @returns the name, or null
 */
function useGenreLabel(slug: string | null): string | null {
  const { i18n } = useTranslation();
  const { genres } = useGenres();
  const genre = genres.find((item) => item.slug === slug);
  return genre === undefined ? null : genreName(genre, i18n.language);
}

/** The fact boxes (kit `.shero .facts`). */
function SeriesFacts({ books }: { books: PublicSeriesBook[] }) {
  const { t } = useAtlasTranslation();
  const genre = useGenreLabel(seriesGenreSlug(books));
  const rating = seriesRating(books);
  const ratingName = rating === null ? null : t(`series.rating.${rating}`);
  return (
    <ul
      aria-label={t('series.reader.factsLabel')}
      className="m-0 flex list-none flex-wrap gap-2 p-0"
    >
      {genre !== null && <li className={factClassName}>{genre}</li>}
      <li className={factClassName}>{t(`series.status.${seriesStatus(books)}`)}</li>
      {rating !== null && ratingName !== null && (
        // relative: the tooltip opens under this box, not under the whole row.
        <li className={`relative ${factClassName}`}>
          {ratingName}
          <InfoTooltip
            isSmall
            tooltipId="series-rating-tip"
            buttonLabel={t('series.reader.ratingTipLabel', { rating: ratingName })}
            text={t(`series.reader.ratingTip.${rating}`)}
          />
        </li>
      )}
      <li className={factClassName}>{t('series.reader.books', { count: books.length })}</li>
      <li className={factClassName}>
        {t('series.chapters', { count: seriesChapterTotal(books) })}
      </li>
    </ul>
  );
}

/**
 * Renders the band.
 *
 * @param props.page - the series page
 * @param props.states - each book's library state, in the books' order
 * @returns the hero section
 */
export function PublicSeriesHero({
  page,
  states,
}: {
  page: PublicSeries;
  states: (StoryLibraryState | null)[];
}) {
  const { t } = useAtlasTranslation();
  const writerName = page.writer.penName ?? page.writer.handle;
  return (
    <section aria-labelledby="series-title" className="bg-hero">
      <PageContainer className="grid items-end gap-6 pt-6 pb-10 min-[1024px]:grid-cols-[auto_minmax(0,1fr)] min-[1024px]:gap-x-10 min-[1200px]:grid-cols-[auto_minmax(0,1fr)_auto] min-[1200px]:gap-12">
        {/* The covers repeat the books' titles listed below, so they are hidden from readers. */}
        <div className="relative z-10 flex items-end gap-4 min-[1024px]:row-span-2 min-[1200px]:row-span-1">
          {page.books.slice(0, COVERS_SHOWN).map((book) => (
            <HeroBookCover key={book.storyId} book={book} writerName={writerName} />
          ))}
        </div>
        <div className="flex min-w-0 flex-col">
          <SeriesFacts books={page.books} />
          <h1
            id="series-title"
            className="m-0 mt-4 mb-2 min-w-0 break-words text-ink-heading type-title min-[600px]:type-display min-[1024px]:type-display-2 min-[1200px]:type-display-1"
          >
            {page.series.name}
          </h1>
          <p className="m-0 mb-4 type-meta">
            {t('series.reader.by')}{' '}
            <Link to={`/u/${encodeURIComponent(page.writer.handle)}`} className="text-inherit">
              {writerName}
            </Link>
          </p>
        </div>
        <div className="min-[1024px]:col-start-2 min-[1200px]:col-start-3">
          <SeriesHeroActions page={page} states={states} />
        </div>
      </PageContainer>
    </section>
  );
}
