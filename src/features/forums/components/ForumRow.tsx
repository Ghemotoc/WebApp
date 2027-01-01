/**
 * ForumRow: one forum on Together: its name (a link to the forum), its line, the subforums inside
 * it, its thread and post numbers and the latest thread (bundle FORUMS-1, part a; S1-E8-01,
 * second criterion; board F01, NEWLOOK-9b).
 *
 * Board F01 (kit .forow): a hairline row of three columns from 1200 px (the rest, 112 px and
 * 260 px, 24 px apart); under it the name and numbers share the first line and the latest thread
 * runs under them. The new-posts dot is gone (Robert, 4 Dec 2026, 13:32 UTC: new things are
 * words, never dots): a forum with posts since the last visit says "New posts" in bold at the
 * start of its line.
 * Who uses it: ForumCategorySection, and ForumPage for the subforums inside a forum.
 * What it calls: ForumLatestPost, MetaLine and boldNumber.
 */
import { Fragment } from 'react';
import { Link } from 'react-router';

import { ForumIconTile } from '@/components/icons/ForumIconTile';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { cn } from '@/lib/utils';
import { forumShowsCounts } from '@/lib/publicCounts';

import type { ForumEntry } from '../api/forumIndex';
import { boldNumber } from '../lib/boldNumber';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumLatestPost } from './ForumLatestPost';

/** What a row needs. */
export interface ForumRowProps {
  forum: ForumEntry;
  /** The subforums inside it, in staff's order; none for a subforum. */
  subforums: ForumEntry[];
}

/**
 * The "Subforums: Fantasy and sci-fi openings, School and everyday life" line (kit .fosubs).
 *
 * @returns the line, or nothing when there are none
 */
function SubforumLinks({ subforums }: { subforums: ForumEntry[] }) {
  const { t } = useForumsTranslation();
  if (subforums.length === 0) return null;
  return (
    <p className="m-0 mt-1 type-meta">
      {t('subforums')}{' '}
      {subforums.map((subforum, index) => (
        <Fragment key={subforum.id}>
          {index > 0 && ', '}
          {/* A link inside a line of text is underlined (axe link-in-text-block). */}
          <Link to={`/forums/${subforum.slug}`} className="text-link underline">
            {subforum.name}
          </Link>
        </Fragment>
      ))}
    </p>
  );
}

/**
 * The forum's line: "New posts" in bold first when there are new posts, then its description.
 * A signed-in reader with nothing new hears "No new posts" (screen readers only), so the state is
 * never told by a missing word alone; a visitor gets neither.
 *
 * @returns the meta line and the hidden words
 */
function ForumLine({ forum }: { forum: ForumEntry }) {
  const { t } = useForumsTranslation();
  const facts: MetaFact[] = [];
  if (forum.hasUnread === true) facts.push({ text: t('unread.newPosts'), kind: 'state' });
  facts.push({ text: forum.description });
  return (
    <>
      {forum.hasUnread === false && <span className="sr-only">{t('unread.none')}</span>}
      <MetaLine facts={facts} />
    </>
  );
}

/**
 * "312 threads" over "4.1k posts", each number in bold (kit .fonum), from five threads on
 * (S1-E20-02).
 *
 * @returns the two lines, or their empty place for a forum with fewer threads
 */
function ForumNumbers({ forum }: { forum: ForumEntry }) {
  const { t, i18n } = useForumsTranslation();
  // Locale-aware short numbers: 4.1k in English, 4,1 K in Romanian (DoD: locale-aware numbers).
  const format = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  // The place stays, so the latest post keeps its column under the rows with numbers.
  if (!forumShowsCounts(forum.threadCount)) return <div />;
  const threads = format.format(forum.threadCount);
  const posts = format.format(forum.postCount);
  return (
    <p className="m-0 flex flex-col gap-1 type-meta">
      <span>
        {boldNumber(t('threadCount', { count: forum.threadCount, formatted: threads }), threads)}
      </span>
      <span>{boldNumber(t('postCount', { count: forum.postCount, formatted: posts }), posts)}</span>
    </p>
  );
}

/**
 * Renders the row.
 *
 * @returns one list item
 */
export function ForumRow({ forum, subforums }: ForumRowProps) {
  return (
    <li
      className={cn(
        // Under 1200 px: the name and numbers on one line, the latest thread across under them.
        'grid grid-cols-[minmax(0,1fr)_96px] items-start gap-x-6 gap-y-2 border-b border-hairline px-1 py-4 [&>*:nth-child(3)]:col-span-2',
        // From 1200 px: three columns, as on the board.
        'min-[1200px]:grid-cols-[minmax(0,1fr)_112px_260px] min-[1200px]:[&>*:nth-child(3)]:col-span-1',
      )}
    >
      <div className="flex min-w-0 items-start gap-4">
        {/* Only a forum has a tile: a subforum and a thread have none (S1-E20-28). */}
        {forum.level === 1 && <ForumIconTile name={forum.icon} />}
        <div className="flex min-w-0 flex-col gap-1">
          <h3 className="m-0 type-long leading-6 font-bold">
            <Link
              to={`/forums/${forum.slug}`}
              className="inline-flex min-h-6 items-center text-ink-heading no-underline hover:underline"
            >
              {forum.name}
            </Link>
          </h3>
          <ForumLine forum={forum} />
          <SubforumLinks subforums={subforums} />
        </div>
      </div>
      <ForumNumbers forum={forum} />
      <ForumLatestPost post={forum.latestPost} isQuiet={!forumShowsCounts(forum.threadCount)} />
    </li>
  );
}
