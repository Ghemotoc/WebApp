/**
 * StoryEndWayOn: the main button after the last chapter of a story (board B06; S1-E21-06).
 *
 * Two forms:
 *   - the story is in a series and a later book is out: "Start book 2", which opens its first
 *     chapter, in a row of its own, and beside it that book's title, its state and its place,
 *     "The Salt Mine Choir  Ongoing · Book 2 of The Salt Mine";
 *   - otherwise: "More by inkwolf", the writer's other stories.
 * Until the series is known an unseen button keeps the place, so a reader never presses a button
 * that changes under their finger. When the series can't be read, "More by" stands there.
 * Which books a reader may see (age, blocks, hidden books) is decided by public_series().
 *
 * Who uses it: ChapterEnd, once the end of the chapter nears the screen.
 * What it calls: useStorySeries (features/atlas), nextBookAfter.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useStorySeries } from '@/features/atlas/hooks/useSeries';

import type { ReaderChapter } from '../api/chapter';
import { nextBookAfter, type StartableBook } from '../lib/nextBook';
import { useChapterEndAboutTranslation } from '../registerChapterEndAboutTranslations';

/**
 * "Start book 2" and the line about that book.
 *
 * @returns the row with the button and the line
 */
function NextBook({ book, seriesName }: { book: StartableBook; seriesName: string }) {
  const { t } = useChapterEndAboutTranslation();
  const state = book.completionStatus === 'completed' ? 'status.completed' : 'status.ongoing';
  return (
    // A row of its own under Like and Chapter comments, so the button and its book read as one thing
    // at every width (Sasha, DESIGN, 1 Jan 2027). The line goes under the button on a phone.
    <div className="flex basis-full flex-wrap items-center gap-x-4 gap-y-3">
      <Link
        to={`/s/${book.slug}/${book.firstChapterCode}`}
        className={buttonClassName({ variant: 'primary' }, 'shrink-0')}
      >
        {t('nextBook.start', { number: book.bookNumber })}
      </Link>
      <p className="m-0 flex min-w-0 flex-1 basis-60 flex-wrap items-baseline gap-x-3 type-meta text-ink-muted">
        <Link
          to={`/s/${book.slug}`}
          className="font-story type-body font-semibold text-ink underline"
        >
          {book.title}
        </Link>
        {/* One span, so a narrow phone moves it to the next line as a whole. */}
        <span>
          {t(state)}
          {' · '}
          {t('nextBook.place', { number: book.bookNumber, series: seriesName })}
        </span>
      </p>
    </div>
  );
}

/**
 * Renders the button for the end of a story.
 *
 * @param props.chapter - the last chapter, for the story's address and its writer
 * @param props.placeholder - the unseen button that keeps the place while the series loads
 * @returns Start book n with its line, More by, or the placeholder
 */
export function StoryEndWayOn(props: { chapter: ReaderChapter; placeholder: ReactNode }) {
  const { slug, writer } = props.chapter.story;
  const { series, isLoading } = useStorySeries(slug);
  const { t } = useTranslation('reading');
  if (isLoading) return props.placeholder;
  const book = series === null ? null : nextBookAfter(series.books, slug);
  if (series !== null && book !== null) {
    return <NextBook book={book} seriesName={series.series.name} />;
  }
  return (
    <Link to={`/u/${writer.handle}/stories`} className={buttonClassName({ variant: 'primary' })}>
      {t('reader.moreBy', { name: writer.displayName })}
    </Link>
  );
}
