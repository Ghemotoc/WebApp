/**
 * SmallForumGroups: "Forums" on Together while the community is young (story S1-E20-03): the
 * groups in two columns from 768 px, each a name and rows with the forum's icon and an arrow, with
 * no counts and no latest post (there are none to show yet); "New posts" when there are some.
 *
 * Who shows it: TogetherSmall. What it calls: LinkRows and ForumIconTile.
 */
import type { ReactNode } from 'react';

import { ForumIconTile } from '@/components/icons/ForumIconTile';
import { LinkRows } from '@/components/ui/LinkRows';

import type { ForumCategory } from '../lib/forumTree';
import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * The line under a forum's name: "New posts" in bold, or for screen readers only "No new posts";
 * nothing for a visitor (S1-E8-04: new things are words).
 *
 * @returns the line, or undefined
 */
function newPostsLine(hasUnread: boolean | null, fresh: string, none: string): ReactNode {
  if (hasUnread === null) return undefined;
  if (hasUnread) return <strong className="text-ink">{fresh}</strong>;
  return <span className="sr-only">{none}</span>;
}

/**
 * Renders the groups.
 *
 * @param props.groups - the categories with their forums, in staff's order
 * @returns the section
 */
export function SmallForumGroups({ groups }: { groups: ForumCategory[] }) {
  const { t } = useForumsTranslation();
  return (
    <section aria-labelledby="together-forums-heading" className="flex flex-col gap-3">
      <h2 id="together-forums-heading" className="m-0 type-heading">
        {t('together.forums')}
      </h2>
      <div className="grid grid-cols-1 gap-x-8 gap-y-6 md:grid-cols-2">
        {groups.map(({ category, forums }) => (
          <div key={category.id} className="flex min-w-0 flex-col gap-1">
            <h3 className="m-0 type-meta font-semibold text-ink-muted">{category.name}</h3>
            <LinkRows
              rows={forums.map(({ forum }) => ({
                to: `/forums/${forum.slug}`,
                label: forum.name,
                line: newPostsLine(forum.hasUnread, t('unread.newPosts'), t('unread.none')),
                leading: <ForumIconTile name={forum.icon} />,
              }))}
            />
          </div>
        ))}
      </div>
    </section>
  );
}
