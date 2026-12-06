/**
 * SeriesHeroActions: the right-hand column of the series page's hero (NEWLOOK-5b; board B20
 * `.shero .acts`): the 52 px main button, the reader's thread under it (a 4 px bar and "Book 2 ·
 * chapter 14 · 93%") and the quiet "Follow the series".
 *
 * The button opens the book seriesNextStep() picks: "Continue book 2, chapter 14" where the reader
 * stopped, "Start reading" (or "Start book 2" past the first book) for the next book they haven't
 * read, and "Read again" once every book is finished. A writer doesn't follow their own series.
 * Who shows it: PublicSeriesHero. What it calls: seriesNextStep (lib/seriesFacts.ts), the
 * library's place helpers and FollowButton (follow_series()).
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import type { StoryLibraryState } from '@/features/library/api/library';
import { continueAddress, continueChapterPlace } from '@/features/library/lib/places';
import { FollowButton } from '@/features/people/components/FollowButton';
import { chapterPhrase } from '@/lib/chapter-kinds';

import type { PublicSeries } from '../api/series';
import { seriesNextStep, type SeriesNextStep } from '../lib/seriesFacts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * The main button's address and words.
 *
 * @param step - what the button does
 * @returns the address and the words
 */
function useStepLink(step: SeriesNextStep): { to: string; words: string } {
  const { t } = useAtlasTranslation();
  const book = step.book.bookNumber;
  if (step.kind === 'continue') {
    const words = chapterPhrase(
      t,
      continueChapterPlace(step.place),
      { numbered: 'series.reader.continueBook', named: 'series.reader.continueBookNamed' },
      { book },
    );
    return { to: continueAddress(step.book.slug, step.place), words };
  }
  const to = `/s/${step.book.slug}/${step.book.firstChapterCode ?? ''}`;
  if (step.kind === 'again') return { to, words: t('series.reader.readAgain') };
  const isFirstBook = book === 1;
  const words = isFirstBook
    ? t('series.reader.startReading')
    : t('series.reader.startBook', { book });
  return { to, words };
}

/** The 52 px main button. */
function SeriesMainButton({ step }: { step: SeriesNextStep }) {
  const { to, words } = useStepLink(step);
  return (
    <Link to={to} className={buttonClassName({ size: 'hero' })}>
      {words}
    </Link>
  );
}

/**
 * The thread under the button: the bar and "Book 2 · chapter 14 · 93%", only while the reader is
 * part way through a book.
 *
 * @returns the bar and the line, or nothing
 */
function SeriesThread({ step }: { step: SeriesNextStep }) {
  const { t } = useAtlasTranslation();
  if (step.kind !== 'continue') return null;
  const { place } = step;
  const chapter = chapterPhrase(t, place.kindPlace, {
    numbered: 'series.reader.threadChapter',
    named: 'series.reader.threadChapterNamed',
  });
  return (
    <div className="mt-1 grid gap-2">
      <div
        role="img"
        aria-label={t('series.reader.threadBarLabel', { percent: place.percent })}
        className="h-1 overflow-hidden rounded-full bg-border"
      >
        <div className="h-1 bg-link" style={{ width: `${place.percent}%` }} />
      </div>
      <p className="m-0 type-meta text-ink-muted">
        {t('series.reader.threadLine', {
          book: step.book.bookNumber,
          chapter,
          percent: place.percent,
        })}
      </p>
    </div>
  );
}

/**
 * Renders the column.
 *
 * @param props.page - the series page
 * @param props.states - each book's library state, in the books' order
 * @returns the button, the thread and Follow
 */
export function SeriesHeroActions({
  page,
  states,
}: {
  page: PublicSeries;
  states: (StoryLibraryState | null)[];
}) {
  const step = page.isMine ? null : seriesNextStep(page.books, states);
  return (
    <div className="flex flex-col items-stretch gap-2 min-[1200px]:min-w-[200px]">
      {step !== null && <SeriesMainButton step={step} />}
      {step !== null && <SeriesThread step={step} />}
      {/* A writer doesn't follow their own series. */}
      {!page.isMine && (
        <FollowButton
          target={{ kind: 'series', slug: page.series.slug }}
          targetLabel={page.series.name}
        />
      )}
    </div>
  );
}
