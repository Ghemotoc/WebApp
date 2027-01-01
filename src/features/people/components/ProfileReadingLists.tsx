/**
 * ProfileReadingLists: "Reading lists 2" on a profile's "Lists and bookshelves" tab, the lists in
 * words two a line (board C06, kit `.words.two`; NEWLOOK-6).
 *
 * Which lists come here: the public lists that hold more books than a bookshelf has places, so
 * they can't stand on a band of ten (a Pro list has no limit on books; Robert, 4 Dec 2026, 11:17
 * UTC). Every other public list stands on its band below (PublicBookshelfBand). Each row is a link
 * to the list's own page: the name in bold, "12 stories" under it and a chevron. The board's
 * description and follower count come with bundle 6's database part (docs/board-fixes.md).
 * Who uses it: ProfileBookshelvesPage. What it calls: readingListAddress for the link.
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import type { ReadingList } from '@/features/library/api/readingLists';
import { readingListAddress } from '@/features/library/lib/readingListAddress';
import { hasSome } from '@/lib/publicCounts';

import { usePeopleTranslation } from '../registerPeopleTranslations';

/**
 * One list in words.
 *
 * @param props.list - the list
 * @returns the list item
 */
function ReadingListRow({ list }: { list: ReadingList }) {
  const { t } = usePeopleTranslation();
  return (
    <li className="min-w-0 border-b border-border">
      <Link
        to={readingListAddress(list.id)}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:underline"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">{list.name}</span>
          {/* From the first story on (S1-E20-02). */}
          {hasSome(list.storyCount) && (
            <span className="type-meta text-ink-muted">
              {t('bookshelves.stories', { count: list.storyCount })}
            </span>
          )}
        </span>
        <ChevronRightIcon size={18} className="flex-none text-ink-muted" />
      </Link>
    </li>
  );
}

/**
 * Renders the section, or nothing when no list is too long for a band.
 *
 * @param props.lists - the long lists, the one changed last first
 * @returns the section or null
 */
export function ProfileReadingLists({ lists }: { lists: readonly ReadingList[] }) {
  const { t } = usePeopleTranslation();
  if (lists.length === 0) return null;
  return (
    <section aria-labelledby="profile-reading-lists" className="flex flex-col gap-4">
      <h2 id="profile-reading-lists" className="m-0 flex items-baseline gap-2 type-h2">
        {t('bookshelves.readingLists')}
        <span className="type-meta text-ink-muted">{lists.length}</span>
      </h2>
      {/* Two a line from 768 px, 32 px apart, each row between two hairlines (kit .words.two). */}
      <ul className="m-0 grid list-none gap-x-8 border-t border-border p-0 min-[768px]:grid-cols-2">
        {lists.map((list) => (
          <ReadingListRow key={list.id} list={list} />
        ))}
      </ul>
    </section>
  );
}
