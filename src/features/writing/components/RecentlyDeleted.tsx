/**
 * RecentlyDeleted: the writer's deleted stories, with undo until the purge date (story S1-E3-05;
 * the same pattern as the board's "Recently deleted" chapters list, Chapters 4.4).
 *
 * New look (board D01, NEWLOOK-7a): the heading in type-h2, then the kit's word rows (`.words`):
 * a line above the list and under each row, the title in bold, a meta line "Deleted 2 days ago ·
 * gone for good on 1 January" and "Undo" as a text button at the row's end. The board draws the
 * whole row as a link to the story page; a deleted story's page is hidden, so the row holds only
 * the Undo button (docs/board-fixes.md). The section shows only when there is something to undo.
 * Who uses it: YourWritingPage. What it calls: useStoryActions → restore_my_story().
 */
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import type { MyStory } from '../api/stories';
import { useStoryActions } from '../hooks/useStoryActions';
import { purgeDateFor } from '../lib/purgeDate';

/**
 * One deleted story: its title, when it went and when it is gone for good, and Undo.
 *
 * @param props.story - the deleted story
 * @param props.isBusy - true while an undo is on its way, so a second press waits
 * @param props.onUndo - brings the story back
 * @returns the list item
 */
function DeletedRow({
  story,
  isBusy,
  onUndo,
}: {
  story: MyStory;
  isBusy: boolean;
  onUndo: () => void;
}) {
  const { t, i18n } = useTranslation('writing');
  const deletedAt = story.deletedAt ?? '';
  const undo = t('deleteStory.undo');
  return (
    <li className="flex min-h-14 items-center gap-3 border-b border-border px-1 py-3">
      <span className="flex min-w-0 flex-1 flex-col">
        <span className="type-label font-semibold break-words text-ink-heading">{story.title}</span>
        <MetaLine
          facts={[
            { text: t('recentlyDeleted.deletedWhen', { when: timeAgo(deletedAt, i18n.language) }) },
            {
              text: t('recentlyDeleted.goneOnLine', {
                date: purgeDateFor(deletedAt, i18n.language),
              }),
            },
          ]}
        />
      </span>
      <button
        type="button"
        disabled={isBusy}
        onClick={onUndo}
        aria-label={`${undo}: ${story.title}`}
        className={buttonClassName({ variant: 'text' }, 'shrink-0')}
      >
        {undo}
      </button>
    </li>
  );
}

/**
 * Renders the section, or nothing when no story is deleted.
 *
 * @param props.stories - the deleted stories still inside their 30 days
 * @returns the section
 */
export function RecentlyDeleted({ stories }: { stories: MyStory[] }) {
  const { t } = useTranslation('writing');
  const { restoreStory } = useStoryActions();
  if (stories.length === 0) return null;
  return (
    <section aria-labelledby="recently-deleted-heading" className="flex flex-col gap-4">
      <h2 id="recently-deleted-heading" className="m-0 type-h2 text-ink-heading">
        {t('recentlyDeleted.heading')}
      </h2>
      <ul className="m-0 list-none border-t border-border p-0">
        {stories.map((story) => (
          <DeletedRow
            key={story.id}
            story={story}
            isBusy={restoreStory.isPending}
            onUndo={() => restoreStory.mutate(story.slug)}
          />
        ))}
      </ul>
    </section>
  );
}
