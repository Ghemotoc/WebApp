/**
 * BookshelfBooks: the books on one bookshelf's page, as drawn on board C02 (bundle 3 for Robert,
 * 25 Nov 2026; redrawn for the website new look in NEWLOOK-6, kit `.bshelf.sh-lilac` and
 * `.slot-wrap`).
 *
 * A lilac band holds the places, five a line from 900 px (three from 600 px, two on phones). Each
 * book is its cover (a link to the story), the 2 px reading thread when the owner has started it,
 * the title, a meta line with the writer and the owner's place ("inkwolf · Chapter 14 of 15"),
 * and for the owner "× Remove" (with Undo, useRemoveFromBookshelf). The free places are dashed
 * and say Empty, each leading to Read (EmptyPlace). A story the owner can no longer see a cover
 * for (moderated, or rated above their age) still shows by title with its Remove, under the band.
 * Who uses it: ReadingListPage. What it calls: BookshelfBook, ReadingThread, EmptyPlace,
 * designsForRow so neighbours never share a design, chapterOfPhrase for the place, and
 * useRemoveFromBookshelf → set_story_in_reading_list().
 */
import { automaticCoverFor, designsForRow } from '@/components/covers/automaticCover';
import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { CrossIcon } from '@/components/icons/CrossIcon';
import { Button } from '@/components/ui/Button';
import { EmptyState } from '@/components/ui/EmptyState';
import { Notice } from '@/components/ui/Notice';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { chapterOfPhrase } from '@/lib/chapter-kinds';

import type { CardPlace } from '../api/library';
import type { ReadingListDetails, ReadingListEntry } from '../api/readingLists';
import { useRemoveFromBookshelf } from '../hooks/useRemoveFromBookshelf';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfBook, ReadingThread } from './BookshelfPlaces';
import { EmptyPlace } from './EmptyPlace';

/** The band: 2 a line on phones, 3 from 600 px, 5 from 900 px, on lilac (board C02). */
const booksGrid =
  'm-0 grid list-none grid-cols-2 items-start gap-x-4 gap-y-8 rounded-card bg-card-lilac p-5 min-[600px]:grid-cols-3 min-[600px]:gap-x-6 min-[900px]:grid-cols-5';

/** What the Remove button needs: the action, or nothing for a reader who isn't the owner. */
type RemoveStory = ((storySlug: string, title: string) => Promise<void>) | null;

/** "× Remove", named after the story ("Remove The Salt Mine Choir from this bookshelf"). */
function RemoveButton({ entry, onRemove }: { entry: ReadingListEntry; onRemove: RemoveStory }) {
  const { t } = useLibraryTranslation();
  if (onRemove === null) return null;
  return (
    <Button
      variant="text"
      className="h-6 self-start type-meta text-ink-heading hover:text-ink-heading"
      aria-label={t('lists.page.removeLabel', { title: entry.title })}
      onClick={() => void onRemove(entry.slug, entry.title)}
    >
      <CrossIcon size={12} />
      {t('lists.page.remove')}
    </Button>
  );
}

/**
 * The meta line under a book's title: the writer, then the owner's place when they started it.
 *
 * @returns the words
 */
function useBookMetaLine(story: ListedStory, place: CardPlace | undefined): string {
  const { t } = useLibraryTranslation();
  if (place === undefined) return story.writer.displayName;
  // CALM-6 and CHAPTER-KINDS: "of N" once a last chapter is marked, a prologue by its name.
  const where = chapterOfPhrase(t, place.kindPlace, {
    numberedOf: 'lists.page.chapterOf',
    numbered: 'lists.page.chapterNumberOnly',
    named: 'lists.page.chapterNamed',
  });
  return `${story.writer.displayName} · ${where}`;
}

/** One book: the cover, the thread, the title, the meta line, then Remove for the owner. */
function BookCard(props: {
  story: ListedStory;
  cover: DrawnCoverChoice;
  place: CardPlace | undefined;
  onRemove: RemoveStory;
}) {
  const { story } = props;
  const metaLine = useBookMetaLine(story, props.place);
  return (
    <li className="flex min-w-0 flex-col gap-1">
      <BookshelfBook story={story} cover={props.cover} />
      <ReadingThread place={props.place} />
      <span className="mt-1 type-label font-semibold [overflow-wrap:anywhere] text-ink-heading">
        {story.title}
      </span>
      <span className="type-meta [overflow-wrap:anywhere] text-ink-muted">{metaLine}</span>
      <RemoveButton entry={story} onRemove={props.onRemove} />
    </li>
  );
}

/** The owner's stories that have no cover to show here, each with its Remove. */
function HiddenEntries(props: { entries: ReadingListEntry[]; onRemove: RemoveStory }) {
  if (props.entries.length === 0) return null;
  return (
    <ul className="m-0 list-none p-0">
      {props.entries.map((entry) => (
        <li
          key={entry.slug}
          className="flex items-center justify-between gap-3 border-t border-hairline py-2"
        >
          <span className="min-w-0 break-words text-ink-heading">{entry.title}</span>
          <RemoveButton entry={entry} onRemove={props.onRemove} />
        </li>
      ))}
    </ul>
  );
}

/** What the books need. */
export interface BookshelfBooksProps {
  /** The bookshelf, with its books (covers) and, for the owner, its entries. */
  list: ReadingListDetails;
  /** How many books one bookshelf holds (reading_list_stories_max). */
  places: number;
  /** The owner's place in each story, by address (my_library()); empty for anyone else. */
  readingPlaces: Record<string, CardPlace>;
}

/**
 * Renders the books, and for the owner the places left and the Remove buttons.
 *
 * @returns the band, or one line for someone else's empty bookshelf
 */
export function BookshelfBooks({ list, places, readingPlaces }: BookshelfBooksProps) {
  const { t } = useLibraryTranslation();
  const { remove, hasFailed } = useRemoveFromBookshelf(list.id);
  // Step 1: someone else's empty bookshelf says so in one line.
  if (!list.isOwn && list.covers.length === 0) {
    return (
      <EmptyState title={t('lists.page.emptyTitle')} description={t('lists.page.emptyOther')} />
    );
  }
  // Step 2: the books, worked out together so neighbours never share a design (S1-E3-13).
  const covers = designsForRow(list.covers);
  const onRemove: RemoveStory = list.isOwn ? remove : null;
  const shownSlugs = new Set(list.covers.map((story) => story.slug));
  const hiddenEntries = list.entries.filter((entry) => !shownSlugs.has(entry.slug));
  // Step 3: for the owner, the places left on the shelf, each a dashed Empty.
  const emptyCount = list.isOwn
    ? Math.max(0, places - list.covers.length - hiddenEntries.length)
    : 0;
  return (
    <div className="flex flex-col gap-4">
      <ul className={booksGrid}>
        {list.covers.map((story, index) => (
          <BookCard
            key={story.slug}
            story={story}
            cover={covers[index] ?? automaticCoverFor(story.id)}
            place={readingPlaces[story.slug]}
            onRemove={onRemove}
          />
        ))}
        {Array.from({ length: emptyCount }, (_, position) => (
          <li key={`empty-${String(position)}`} className="min-w-0">
            <EmptyPlace shelfName={list.name} />
          </li>
        ))}
      </ul>
      <HiddenEntries entries={hiddenEntries} onRemove={onRemove} />
      <div aria-live="polite">
        {hasFailed && <Notice tone="error">{t('lists.errors.saveFailed')}</Notice>}
      </div>
    </div>
  );
}
