/**
 * ForumCategorySection: one category on Together: its name with "4 forums" beside it, then its
 * forums (bundle FORUMS-1, part a; S1-E8-01; board 5.1). Categories are text only, with no
 * picture (bundle G4; DESIGN thread, 8 Nov 2026).
 * Since CALM-7c (board simplified/New-Together) a category is not a card: a heading and hairline
 * rows under it.
 * Board F01 (NEWLOOK-9b; kit .fogrp, .sh .count-l, .forows): the heading in 24/30 with the count
 * 12 px after it in the meta type, and a hairline above the first row. The category's own "Mark
 * as read" is gone with the board: "Mark all as read" sits under the page's heading and each
 * forum's page keeps its own (docs/board-fixes.md).
 *
 * Who uses it: ForumsPage. What it calls: ForumRow for each forum.
 */
import type { ForumCategory } from '../lib/forumTree';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumRow } from './ForumRow';

/**
 * Renders the category.
 *
 * @param group - the category and its forums
 * @returns a section, named by the category's heading
 */
export function ForumCategorySection({ group }: { group: ForumCategory }) {
  const { t } = useForumsTranslation();
  const { category, forums } = group;
  const headingId = `forum-category-${category.slug}`;
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-3">
      <header className="flex flex-wrap items-baseline gap-x-3">
        <h2 id={headingId} className="m-0 type-heading">
          {category.name}
        </h2>
        <span className="type-meta">{t('forumCount', { count: forums.length })}</span>
      </header>
      <ul className="m-0 list-none border-t border-hairline p-0">
        {forums.map(({ forum, subforums }) => (
          <ForumRow key={forum.id} forum={forum} subforums={subforums} />
        ))}
      </ul>
    </section>
  );
}
