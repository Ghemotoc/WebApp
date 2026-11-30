/**
 * PublicSeriesBook: one book on the reader's series page (story PREMIUM-2a, board B20): the cover,
 * "Book 1", the title as a link to the story page, a meta line (state, chapters, rating), the
 * blurb and the book's read button: Start reading, Continue or Read again (PREMIUM-2d). The first
 * book's button is the page's main one.
 * Who uses it: PublicSeriesPage. What it calls: StoryCoverArt, DrawnCover, MetaLine and
 * StoryReadButton.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { MetaLine } from '@/components/ui/MetaLine';
import { StoryReadButton } from '@/features/library/components/StoryReadingActions';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import type { PublicSeriesBook as Book } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';
import { languageAttributes } from '@/lib/text-direction';

/**
 * Renders the book.
 *
 * @param props.book - the book as public_series() lists it
 * @param props.writerName - the name the Picture label shows
 * @param props.isMain - whether its button is the page's main one
 * @returns the list item
 */
export function PublicSeriesBook({
  book,
  writerName,
  isMain,
}: {
  book: Book;
  writerName: string;
  isMain: boolean;
}) {
  const { t } = useAtlasTranslation();
  const cover = { ...book, id: book.storyId };
  return (
    <li className="flex min-w-0 flex-col gap-4 border-b border-hairline pb-6 sm:flex-row">
      {/* The cover repeats the title beside it, so it is hidden from screen readers. */}
      <StoryCoverArt
        story={{ ...book, writer: { displayName: writerName } }}
        className="w-36 shrink-0"
        drawn={
          <DrawnCover
            title={book.title}
            choice={resolveCoverChoice(cover)}
            size="tile"
            isDecorative
            className="w-36 shrink-0"
          />
        }
      />
      <div className="flex min-w-0 flex-1 flex-col gap-2">
        <span className="type-meta">{t('series.bookNumber', { number: book.bookNumber })}</span>
        <h3 className="m-0 type-subheading break-words" {...languageAttributes(book.languageCode)}>
          <Link to={`/s/${book.slug}`} className="text-ink-heading underline">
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
          <p className="m-0 type-body break-words" {...languageAttributes(book.languageCode)}>
            {book.blurb}
          </p>
        )}
        {/* Start reading, Continue or Read again, from where this reader is in the book. */}
        <div className="self-start">
          <StoryReadButton
            storySlug={book.slug}
            firstChapterCode={book.firstChapterCode}
            isMain={isMain}
            storyTitle={book.title}
          />
        </div>
      </div>
    </li>
  );
}
