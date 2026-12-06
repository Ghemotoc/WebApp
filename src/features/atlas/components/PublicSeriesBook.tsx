/**
 * PublicSeriesBook: one book on the reader's series page (story PREMIUM-2a; redrawn to board B20
 * `.book` in NEWLOOK-5b): "Book 1", the title as a link to the story page, a meta line (the state
 * in bold, the chapters, the rating), the blurb, the reader's thread in that book ("Read · 9 of 9
 * chapters" or "Chapter 14 · 93%", 320 px at most) and a small quiet "Story page". Books are
 * separated by a line above each and one under the last.
 *
 * The board's "next chapter Friday" in place of the rating waits for the 5b database part, which
 * gives each book its weekday (docs/board-fixes.md, "B20 next chapter day"). The page's one main
 * button sits in the hero (SeriesHeroActions), so no book carries a read button of its own.
 * Who uses it: PublicSeriesPage. What it calls: MetaLine and the library's chapterPhrase helpers.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import type { StoryLibraryState } from '@/features/library/api/library';
import { chapterPhrase } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';

import type { PublicSeriesBook as Book } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * The thread under the blurb: the bar and its line, for a book the reader finished or stopped in.
 *
 * @returns the thread, or nothing for a book the reader hasn't opened
 */
function BookThread({ book, state }: { book: Book; state: StoryLibraryState | null }) {
  const { t } = useAtlasTranslation();
  const place = state?.place ?? null;
  const hasFinished = state?.shelf === 'finished';
  if (place === null && !hasFinished) return null;
  // Step 1: the line, "Read · 9 of 9 chapters" once finished, else "Chapter 14 · 93%".
  let percent = 100;
  let line = t('series.reader.bookFinished', {
    read: book.chapterCount,
    count: book.chapterCount,
  });
  if (!hasFinished && place !== null) {
    percent = place.percent;
    const chapter = chapterPhrase(t, place.kindPlace, {
      numbered: 'series.reader.bookChapter',
      named: 'series.reader.bookChapterNamed',
    });
    line = t('series.reader.bookPlace', { chapter, percent });
  }
  // Step 2: the 4 px bar and the line under it (kit `.thr`).
  return (
    <div className="grid w-full max-w-[320px] gap-2">
      <div
        role="img"
        aria-label={t('series.reader.threadBarLabel', { percent })}
        className="h-1 overflow-hidden rounded-full bg-border"
      >
        <div className="h-1 bg-link" style={{ width: `${percent}%` }} />
      </div>
      <p className="m-0 type-meta text-ink-muted">{line}</p>
    </div>
  );
}

/**
 * Renders the book.
 *
 * @param props.book - the book as public_series() lists it
 * @param props.state - the reader's library state of the book (null: none, or signed out)
 * @returns the list item
 */
export function PublicSeriesBook({ book, state }: { book: Book; state: StoryLibraryState | null }) {
  const { t } = useAtlasTranslation();
  return (
    <li className="grid justify-items-start gap-2 border-t border-border py-6 last:border-b">
      <p className="m-0 eyebrow">{t('series.bookNumber', { number: book.bookNumber })}</p>
      <h3 className="m-0 type-heading break-words" {...languageAttributes(book.languageCode)}>
        <Link to={`/s/${book.slug}`} className="text-ink-heading no-underline hover:underline">
          {book.title}
        </Link>
      </h3>
      <MetaLine
        facts={[
          { text: t(`series.status.${book.completionStatus}`), kind: 'state' },
          { text: t('series.chapters', { count: book.chapterCount }) },
          { text: t(`series.rating.${book.rating}`) },
        ]}
      />
      {book.blurb !== '' && (
        <p
          className="m-0 type-body break-words text-ink"
          {...languageAttributes(book.languageCode)}
        >
          {book.blurb}
        </p>
      )}
      <BookThread book={book} state={state} />
      <Link
        to={`/s/${book.slug}`}
        aria-label={t('series.reader.storyPageLabel', { title: book.title })}
        className={buttonClassName({ variant: 'secondary', size: 'small' })}
      >
        {t('series.reader.storyPage')}
      </Link>
    </li>
  );
}
