/**
 * SeriesBookRow: one book on the series Atlas home (story PREMIUM-2a, board E40): the cover,
 * "Book 1", the title (a link to that book's own Atlas), a meta line with its state, chapters and
 * rating, and Earlier and Later, which change the order readers see on the series page.
 * Who uses it: SeriesAtlasPage. What it calls: SeriesBookCover, MetaLine, SeriesMoveButtons.
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import type { MyStory } from '@/features/writing/api/stories';

import type { SeriesAtlasBook } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesBookCover } from './SeriesBookCover';
import { SeriesMoveButtons } from './SeriesMoveButtons';

/** What the row needs. */
interface SeriesBookRowProps {
  book: SeriesAtlasBook;
  /** The writer's own copy of the story, for its cover; undefined while it loads. */
  story: MyStory | undefined;
  isFirst: boolean;
  isLast: boolean;
  onMove: (direction: 'earlier' | 'later') => void;
}

/**
 * Renders the row.
 *
 * @returns the book's card
 */
export function SeriesBookRow({ book, story, isFirst, isLast, onMove }: SeriesBookRowProps) {
  const { t } = useAtlasTranslation();
  return (
    <li className="flex min-w-0 items-center gap-4 rounded-card border border-border bg-surface p-4">
      {story !== undefined && <SeriesBookCover story={story} className="w-20 shrink-0" />}
      <div className="flex min-w-0 flex-1 flex-col gap-1">
        <span className="type-meta">{t('series.bookNumber', { number: book.position })}</span>
        <Link
          to={`/plan/s/${book.slug}`}
          className="type-body font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {book.title}
        </Link>
        <MetaLine
          facts={[
            { text: t(`series.status.${book.completionStatus}`), kind: 'state' },
            { text: t('series.chapters', { count: book.chapterCount }) },
            { text: t(`series.rating.${book.rating}`) },
          ]}
        />
      </div>
      <SeriesMoveButtons
        earlierLabel={t('series.atlas.earlier', { title: book.title })}
        laterLabel={t('series.atlas.later', { title: book.title })}
        isFirst={isFirst}
        isLast={isLast}
        onMove={onMove}
      />
    </li>
  );
}
