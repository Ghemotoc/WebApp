/**
 * SeriesBookRow: one book on the series Atlas home (story PREMIUM-2a; redrawn to board E40 in
 * NEWLOOK-8b): a white card with the 80 px cover, "Book 1" in the facts line, the title (a link to that
 * book's own Atlas), a meta line with its writing status, what is out and its rating, the line
 * "8 series characters, 2 only in this book" once the database counts them, and Earlier and Later
 * at the top right, which change the order readers see on the series page.
 * Who uses it: SeriesAtlasPage. What it calls: SeriesBookCover, MetaLine, SeriesMoveButtons,
 * planPublishedFact (with the plan from my_story_plans(), passed in).
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import type { MyStory } from '@/features/writing/api/stories';

import type { SeriesAtlasBook } from '../api/series';
import type { StoryPlanSummary } from '../api/storyPlanList';
import { planPublishedFact } from '../lib/planRowFacts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesBookCover } from './SeriesBookCover';
import { SeriesMoveButtons } from './SeriesMoveButtons';

/** What the row needs. */
interface SeriesBookRowProps {
  book: SeriesAtlasBook;
  /** The writer's own copy of the story, for its cover; undefined while it loads. */
  story: MyStory | undefined;
  /** The story's plan, for its writing status; undefined while it loads or with no plan. */
  plan: StoryPlanSummary | undefined;
  isFirst: boolean;
  isLast: boolean;
  onMove: (direction: 'earlier' | 'later') => void;
}

/**
 * The meta line's facts: the plan's writing status (else the story's state) in bold, what is out,
 * then the rating.
 */
function useBookFacts(
  book: SeriesAtlasBook,
  story: MyStory | undefined,
  plan: StoryPlanSummary | undefined,
) {
  const { t } = useAtlasTranslation();
  const bookNumber = { text: t('series.bookNumber', { number: book.position }) };
  if (plan === undefined || story === undefined) {
    return [
      { text: t(`series.status.${book.completionStatus}`), kind: 'state' as const },
      bookNumber,
      { text: t('series.chapters', { count: book.chapterCount }) },
      { text: t(`series.rating.${book.rating}`) },
    ];
  }
  const published = planPublishedFact(plan, story.categorySlug);
  const publishedWords =
    published.kind === 'notPublished'
      ? t('home.notPublished')
      : t(`home.${published.kind}`, { count: published.count });
  return [
    { text: t(`writingStatus.${plan.writingStatus}`), kind: 'state' as const },
    bookNumber,
    { text: publishedWords },
    { text: t(`series.rating.${book.rating}`) },
  ];
}

/** "8 series characters, 2 only in this book", once the database counts them. */
function CharactersLine({ book }: { book: SeriesAtlasBook }) {
  const { t } = useAtlasTranslation();
  if (book.seriesCharacterCount === undefined || book.ownCharacterCount === undefined) return null;
  return (
    <p className="m-0 type-body text-ink">
      {t('series.atlas.bookCharacters', {
        count: book.seriesCharacterCount,
        own: book.ownCharacterCount,
      })}
    </p>
  );
}

/**
 * Renders the row.
 *
 * @returns the book's card
 */
export function SeriesBookRow({ book, story, plan, isFirst, isLast, onMove }: SeriesBookRowProps) {
  const { t } = useAtlasTranslation();
  const facts = useBookFacts(book, story, plan);
  return (
    <li className="flex min-w-0 flex-wrap items-start gap-4 rounded-card border border-border bg-editor-paper p-4">
      {story !== undefined && (
        <SeriesBookCover story={story} className="w-14 shrink-0 min-[640px]:w-20" />
      )}
      <div className="flex min-w-0 flex-1 basis-48 flex-col gap-1">
        <Link
          to={`/plan/s/${book.slug}`}
          className="font-heading type-subheading font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {book.title}
        </Link>
        <MetaLine facts={facts} />
        <CharactersLine book={book} />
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
