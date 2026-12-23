/**
 * WriterStoryRow: one story in "Story by story" on Writing (board D01's `.sbs` row, NEWLOOK-7a;
 * user story 5.1).
 *
 * The row: a 72 px cover, the title as a link to the story's chapters (Manage chapters), and the
 * meta line ("Ongoing · Young Adult · 3 chapters out · 153 reads", writerStoryFacts). An open row, as the
 * board draws the first story, adds "Chapters" and "See all stats" at its right and the numbers per
 * chapter under it (ChapterStatsTable). A closed row has the small quiet "Open" button instead and
 * names the chapter waiting in draft ("· chapter 8 in draft"). "Open" is a disclosure: it opens
 * the row in place (aria-expanded), so every story's numbers and links stay one press away; the
 * board doesn't say where it leads, so this is the builder's reading (docs/board-fixes.md).
 * A story with nothing out reads "Only you · nothing published yet" with "Write chapter one".
 * Who uses it: StoryByStory. What it calls: StoryCoverArt and DrawnCover, writerStoryFacts,
 * the dashboard helpers, ChapterStatsTable and NewChapterButton.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import type { DashboardChapter } from '../api/dashboard';
import type { MyStory } from '../api/stories';
import { latestDraftOf, storyReadsTotal } from '../lib/dashboardChapters';
import { formatShownCount } from '../lib/dashboardNumbers';
import { writerStoryFacts } from '../lib/writerStoryFacts';

import { ChapterStatsTable } from './ChapterStatsTable';
import { NewChapterButton } from './NewChapterButton';

/** What a row needs. */
export interface WriterStoryRowProps {
  story: MyStory;
  cover: DrawnCoverChoice;
  /** The story's chapters with their numbers, from the dashboard. */
  chapterNumbers: DashboardChapter[];
  /** Whether the row shows its links and table. */
  isOpen: boolean;
  onOpenChange: (isOpen: boolean) => void;
}

/** The small quiet button of a row's right side (kit btn-s, 36 px). */
const smallQuiet = buttonClassName({ variant: 'secondary', size: 'small' });

/** The 72 px cover at the row's left (kit .sbs .cv). */
function RowCover({ story, cover }: { story: MyStory; cover: DrawnCoverChoice }) {
  const coverWidth = 'w-[72px] shrink-0';
  return (
    <StoryCoverArt
      story={story}
      className={coverWidth}
      drawn={
        <DrawnCover
          title={story.title}
          choice={cover}
          size="tile"
          isDecorative
          className={coverWidth}
        />
      }
    />
  );
}

/** An open row's two text links: Chapters and See all stats (board D01). */
function OpenRowLinks({ slug, title }: { slug: string; title: string }) {
  const { t } = useTranslation('writing');
  const textLink = buttonClassName({ variant: 'text' }, 'h-auto');
  return (
    // min-w-0, not shrink-0: a shrink-0 item sizes at its widest line, so at 320 px the links
    // pushed the row past the screen (size and fit rules, rule 21).
    <span className="flex max-w-full min-w-0 flex-wrap items-center gap-4">
      <Link to={`/write/s/${slug}/chapters`} className={textLink}>
        {t('storyCard.chapters')}
        <span className="sr-only"> {title}</span>
      </Link>
      <Link to={`/write/stats/${slug}`} className={textLink}>
        {t('storyCard.seeAllStats')}
        <span className="sr-only"> {title}</span>
      </Link>
    </span>
  );
}

/**
 * Whether one of the story's live chapters is out (board D01: a story with none offers its first
 * chapter instead of "Open").
 *
 * @param story - the writer's story with its live chapters
 * @returns true when a live chapter is published
 */
function hasPublishedChapter(story: MyStory): boolean {
  return story.chapters.some((chapter) => chapter.status === 'published');
}

/**
 * The row's right side: the open row's links, "Open" on a closed one, or "Write chapter one".
 *
 * @param props - the story, whether it is open and the toggle
 * @returns the links or the button
 */
function RowAction({
  story,
  isOpen,
  onOpenChange,
  tableId,
}: {
  story: MyStory;
  isOpen: boolean;
  onOpenChange: (isOpen: boolean) => void;
  tableId: string;
}) {
  const { t } = useTranslation('writing');
  // Step 1: nothing out yet: the writer's next step is the first chapter (board D01, "Room 12"),
  // or the draft already started. Read from the live chapters, not first_published_at: that stamp
  // stays after every chapter is deleted, and such a story starts again from chapter one.
  if (!hasPublishedChapter(story)) {
    const started = story.chapters.at(-1);
    if (started !== undefined) {
      return (
        <Link to={`/write/s/${story.slug}/c/${started.code}`} className={smallQuiet}>
          {t('storyCard.continueChapter', { number: started.position })}
          <span className="sr-only"> {story.title}</span>
        </Link>
      );
    }
    return (
      <NewChapterButton
        slug={story.slug}
        label={t('storyCard.writeChapterOne')}
        variant="secondary"
        size="small"
      />
    );
  }
  // Step 2: an open row shows its links; a closed one the "Open" disclosure.
  if (isOpen) return <OpenRowLinks slug={story.slug} title={story.title} />;
  return (
    <button
      type="button"
      aria-expanded={false}
      aria-controls={tableId}
      onClick={() => onOpenChange(true)}
      className={smallQuiet}
    >
      {t('storyCard.open')}
      <span className="sr-only"> {story.title}</span>
    </button>
  );
}

/**
 * Renders one row.
 *
 * @param props - the story, its cover and numbers, and whether it is open
 * @returns the article
 */
export function WriterStoryRow({
  story,
  cover,
  chapterNumbers,
  isOpen,
  onOpenChange,
}: WriterStoryRowProps) {
  const { t, i18n } = useTranslation('writing');
  const reads = storyReadsTotal(chapterNumbers);
  const draft = isOpen ? undefined : latestDraftOf(chapterNumbers);
  const facts = writerStoryFacts(story, t, {
    reads: reads === null ? null : formatShownCount(reads, i18n.language, ''),
    readCount: reads ?? 0,
    draftNumber: draft?.position ?? null,
  });
  const titleId = `story-${story.id}-title`;
  const tableId = `story-${story.id}-numbers`;
  const showsTable = isOpen && hasPublishedChapter(story) && chapterNumbers.length > 0;
  return (
    <article aria-labelledby={titleId} className="flex gap-5 border-t border-border py-4">
      <RowCover story={story} cover={cover} />
      <div className="flex min-w-0 flex-1 flex-col gap-4">
        <div className="flex flex-wrap items-start justify-between gap-x-6 gap-y-2">
          <div className="flex min-w-0 flex-col">
            <h3 id={titleId} className="m-0 type-subheading break-words">
              <Link
                to={`/write/s/${story.slug}/chapters`}
                className="text-ink-heading no-underline hover:underline"
              >
                {story.title}
              </Link>
            </h3>
            <MetaLine facts={facts} />
          </div>
          <RowAction story={story} isOpen={isOpen} onOpenChange={onOpenChange} tableId={tableId} />
        </div>
        {showsTable && (
          <div id={tableId}>
            <ChapterStatsTable storyTitle={story.title} chapters={chapterNumbers} />
          </div>
        )}
      </div>
    </article>
  );
}
