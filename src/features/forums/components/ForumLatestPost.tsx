/**
 * ForumLatestPost: the latest thread of a forum row: the writer's circle as a link to their
 * profile, the thread's title as a link, then who wrote it and how long ago (bundle FORUMS-1,
 * part a; board 5.1). Since CALM-7c the "Latest post" eyebrow, the left rule and the Staff pill
 * are gone; a staff writer gets "Staff" as the line's first fact, in bold.
 * Board F01 (NEWLOOK-9b; kit .folast): the 32 px circle at the left, 12 px from the title in
 * Inter 600 13/18, and the "name · 12 min ago" line under it.
 *
 * Who uses it: ForumRow. What it calls: PersonAvatar, timeAgo from the comments feature for the
 * locale-aware "12 min ago", and MetaLine.
 */
import { Link } from 'react-router';

import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import type { ForumLatestPost as LatestPost } from '../api/forumIndex';
import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * The writer's circle, a link to their profile when the account still has a username.
 *
 * @returns the 32 px circle, linked or plain
 */
function WriterCircle({ post }: { post: LatestPost }) {
  const circle = <PersonAvatar name={post.writerName} handle={post.writerHandle} size="small" />;
  // A deleted account has no username, so there is no profile to open.
  if (post.writerHandle === '') return circle;
  return (
    <Link
      to={`/u/${post.writerHandle}`}
      // A shortcut for the mouse only, left out for screen readers and the keyboard: a circle
      // named after the writer would not match its visible initials (axe), and the row's own
      // link already leads on.
      aria-hidden="true"
      tabIndex={-1}
      className="inline-flex size-8 flex-none rounded-full"
    >
      {circle}
    </Link>
  );
}

/**
 * Renders the block.
 *
 * @param props.post - the latest post, or null when the forum has none
 * @param props.isQuiet - true below the threshold that shows counts: say nothing about being empty
 * @returns the circle, the thread link and its line, or "No posts yet", or an empty place
 */
export function ForumLatestPost({
  post,
  isQuiet = false,
}: {
  post: LatestPost | null;
  isQuiet?: boolean;
}) {
  const { t, i18n } = useForumsTranslation();
  // S1-E20-03: a young forum says neither "0 threads" nor "No posts yet"; the place stays.
  if (post === null && isQuiet) return <div />;
  if (post === null) {
    return <p className="m-0 type-meta">{t('noPosts')}</p>;
  }
  // Step 1: the line under the title: Staff first when it applies, then the writer and the time.
  const facts: MetaFact[] = [];
  if (post.isStaff) facts.push({ text: t('staff'), kind: 'state' });
  facts.push({ text: post.writerName });
  facts.push({ text: timeAgo(post.postedAt, i18n.language) });
  // Step 2: the circle beside the title and its line.
  return (
    <div className="flex min-w-0 items-start gap-3">
      <WriterCircle post={post} />
      <div className="flex min-w-0 flex-col gap-1">
        <span className="sr-only">{t('latestPost')}</span>
        <Link
          to={post.threadAddress}
          className="type-meta font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {post.threadTitle}
        </Link>
        <MetaLine facts={facts} />
      </div>
    </div>
  );
}
