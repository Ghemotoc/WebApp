/**
 * ProfileRecentPosts: "Recent posts in Together", the person's three latest forum posts this
 * reader may read (bundle 3 of "Build: the full design as user stories", board C04; Robert, 25 Nov
 * 2026, 09:50 UTC: no widget missing between the canvas and the live site).
 *
 * As drawn (NEWLOOK-6, kit `.words`): the heading with "View 128" at the right (Together, as the
 * board links it), then one row a post: the thread's title over a meta line with the forum's name
 * and how long ago ("First chapters · 2 days ago"), and a chevron at the end; the whole row links
 * to the post in its thread. The board's reply count waits for profile_activity() to return it
 * (docs/board-fixes.md). Nothing is
 * drawn while the person has no post this reader may read: private and class spaces stay private
 * (profile_activity() counts and lists only forum_post_state_for_caller() = 'live').
 * Who uses it: WriterProfilePage. What it calls: useProfileActivity → profile_activity().
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { MetaLine } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import { recentPostHref, type ProfileRecentPost } from '../api/profileActivity';
import { useProfileActivity } from '../hooks/useProfileActivity';
import { usePeopleTranslation } from '../registerPeopleTranslations';

/** One post: the thread's title and where and when it was posted. */
function RecentPostRow({ post }: { post: ProfileRecentPost }) {
  const { i18n } = usePeopleTranslation();
  return (
    <li className="border-b border-border">
      <Link
        to={recentPostHref(post)}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:underline"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">
            {post.threadTitle}
          </span>
          <MetaLine
            facts={[{ text: post.forumName }, { text: timeAgo(post.postedAt, i18n.language) }]}
          />
        </span>
        <ChevronRightIcon size={18} className="flex-none text-ink-muted" />
      </Link>
    </li>
  );
}

/** The heading with "View 128" at the right, to Together. */
function PostsHeading({ postCount }: { postCount: number }) {
  const { t, i18n } = usePeopleTranslation();
  const shown = new Intl.NumberFormat(i18n.language).format(postCount);
  return (
    <div className="mb-4 flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
      <h2 id="profile-posts-heading" className="m-0 type-h2 text-ink-heading">
        {t('activity.recentPostsHeading')}
      </h2>
      <Link
        to="/forums"
        aria-label={t('overview.viewPostsLabel', { count: postCount, shown })}
        className="type-label font-semibold text-link underline"
      >
        {t('overview.view', { shown })}
      </Link>
    </div>
  );
}

/**
 * Renders the section, or nothing when there is no post to show.
 *
 * @param props.handle - the profile's username
 * @returns the section
 */
export function ProfileRecentPosts({ handle }: { handle: string }) {
  const activity = useProfileActivity(handle).data ?? null;
  if (activity === null || activity.recentPosts.length === 0) return null;
  return (
    <section aria-labelledby="profile-posts-heading" className="flex min-w-0 flex-col">
      <PostsHeading postCount={activity.postCount} />
      <ul className="m-0 list-none border-t border-border p-0">
        {activity.recentPosts.map((post) => (
          <RecentPostRow
            key={`${post.forumSlug}-${String(post.threadNumber)}-${String(post.postNumber)}`}
            post={post}
          />
        ))}
      </ul>
    </section>
  );
}
