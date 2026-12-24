/**
 * StoryByStory: "Story by story" on Writing (board D01, NEWLOOK-7a; user story 5.1; filter from
 * S1-E3-05).
 *
 * The heading with the number of stories beside it in meta type ("Story by story 4"), then the
 * filter Every story, Ongoing and Completed in the kit's `.tabs` look (40 px, the control edge, the
 * selected fill; as LibraryTabs draws it), as buttons with aria-pressed because they filter the
 * list in place rather than open another address, then one WriterStoryRow per story. The first story with a chapter out opens on
 * arrival, as the board draws it; the others open with their "Open" button and stay open.
 * Who uses it: YourWritingPage. What it calls: WriterStoryRow and the automatic cover
 * helpers; the stories come from useMyStories, the numbers from useWriterDashboard.
 */
import { useState } from 'react';

import { automaticCoverFor, designsForRow } from '@/components/covers/automaticCover';
import { EmptyState } from '@/components/ui/EmptyState';
import { Notice } from '@/components/ui/Notice';
import { cn } from '@/lib/utils';

import type { DashboardChapter } from '../api/dashboard';
import type { MyStory } from '../api/stories';
import type { useMyStories } from '../hooks/useMyStories';
import { liveStoriesFor, type StatusFilter } from '../lib/liveStories';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

import { WriterStoryRow } from './WriterStoryRow';

/** The filter's three choices, in the board's order. */
const statusFilters: readonly StatusFilter[] = ['all', 'ongoing', 'completed'];

/**
 * The filter row, named "Show" for screen readers (board D01 draws no label).
 *
 * @param props.value - the choice now
 * @param props.onChange - called with the pressed choice
 * @returns the group of three buttons
 */
function StatusTabs({
  value,
  onChange,
}: {
  value: StatusFilter;
  onChange: (value: StatusFilter) => void;
}) {
  const { t } = useYourWritingTranslation();
  return (
    <div role="group" aria-label={t('status.filterLabel')} className="flex flex-wrap gap-2">
      {statusFilters.map((filter) => {
        const isChosen = filter === value;
        return (
          <button
            key={filter}
            type="button"
            aria-pressed={isChosen}
            onClick={() => onChange(filter)}
            className={cn(
              'inline-flex h-10 cursor-pointer items-center rounded-field border px-4 type-body',
              isChosen
                ? 'border-chip-on bg-chip-on font-semibold text-chip-on-text'
                : 'button-glass',
            )}
          >
            {t(`status.${filter}`)}
          </button>
        );
      })}
    </div>
  );
}

/**
 * The rows, with the open state: the first story with a chapter out opens by itself.
 *
 * @param props.stories - the stories that match the filter
 * @param props.chapterNumbers - every chapter's numbers, from the dashboard
 * @returns the list of rows
 */
function StoryRows({
  stories,
  chapterNumbers,
}: {
  stories: MyStory[];
  chapterNumbers: DashboardChapter[];
}) {
  const [openedIds, setOpenedIds] = useState<ReadonlySet<string>>(new Set());
  const firstOutId = stories.find((story) => story.firstPublishedAt !== null)?.id;
  // Automatic covers come from each story's ID; two neighbours never share a design (S1-E3-13).
  const covers = designsForRow(stories);
  return (
    <div className="flex flex-col">
      {stories.map((story, index) => (
        <WriterStoryRow
          key={story.id}
          story={story}
          cover={covers[index] ?? automaticCoverFor(story.id)}
          chapterNumbers={chapterNumbers.filter((chapter) => chapter.storySlug === story.slug)}
          isOpen={story.id === firstOutId || openedIds.has(story.id)}
          onOpenChange={() => setOpenedIds((opened) => new Set(opened).add(story.id))}
        />
      ))}
    </div>
  );
}

/**
 * What goes under the filter: a wait, a message, or the rows.
 *
 * @param props - the writer's stories, the filter and the numbers
 * @returns the body, or null while the stories load
 */
function StoriesBody({
  writing,
  filter,
  chapterNumbers,
}: {
  writing: ReturnType<typeof useMyStories>;
  filter: StatusFilter;
  chapterNumbers: DashboardChapter[];
}) {
  const { t } = useYourWritingTranslation();
  if (!writing.isKnown) return null;
  if (!writing.isSignedIn)
    return <p className="m-0 text-ink-muted">{t('yourWriting:signedOut')}</p>;
  if (writing.loadFailed) return <Notice tone="error">{t('errors.loadFailed')}</Notice>;
  const stories = liveStoriesFor(writing.stories, filter);
  // With no story at all the page shows WriteEmptyState, so only a filter can empty this list.
  if (stories.length === 0) return <EmptyState title={t('yourWriting:empty.filteredTitle')} />;
  return <StoryRows stories={stories} chapterNumbers={chapterNumbers} />;
}

/**
 * Renders the section.
 *
 * @param props.writing - the writer's stories
 * @param props.chapterNumbers - every chapter's numbers, from the dashboard
 * @returns the section
 */
export function StoryByStory({
  writing,
  chapterNumbers,
}: {
  writing: ReturnType<typeof useMyStories>;
  chapterNumbers: DashboardChapter[];
}) {
  const { t } = useYourWritingTranslation();
  const [filter, setFilter] = useState<StatusFilter>('all');
  const storyCount = liveStoriesFor(writing.stories, 'all').length;
  return (
    <section aria-labelledby="writing-stories-heading" className="flex flex-col gap-4">
      <h2 id="writing-stories-heading" className="m-0 type-h2 text-ink-heading">
        {t('yourWriting:storiesHeading')}
        {storyCount > 0 && (
          <span className="ml-3 type-meta font-normal text-ink-muted">
            <span aria-hidden="true">{storyCount}</span>
            <span className="sr-only">
              {t('yourWriting:storyCountLabel', { count: storyCount })}
            </span>
          </span>
        )}
      </h2>
      {writing.isSignedIn && <StatusTabs value={filter} onChange={setFilter} />}
      <StoriesBody writing={writing} filter={filter} chapterNumbers={chapterNumbers} />
    </section>
  );
}
