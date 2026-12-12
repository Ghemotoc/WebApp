/**
 * ProfileStoryRow: one of a writer's stories as a row on the profile's Stories tab (board C05, kit
 * `.res`; NEWLOOK-6; story S1-E5-05).
 *
 * As the board draws it: a 96 px cover, the title as a heading linking to the story, a meta line
 * with the state in bold, the category, the chapters, the reads and, for an ongoing story whose
 * last chapter came out this week, "chapter 15 out 2 hours ago"; then the blurb, and a small
 * "+ Follow" at the right (S1-E6-05). The board names the genre where the meta line names the
 * category: a story's genres aren't in the list yet (docs/board-fixes.md).
 * Who uses it: ProfileStoriesPage. What it calls: FollowButton → follow_story(), StoryCoverArt for
 * an uploaded cover, timeAgo for the last chapter.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import { usePeopleTranslation } from '../registerPeopleTranslations';

import { FollowButton } from './FollowButton';

/** What one row needs. */
export interface ProfileStoryRowProps {
  story: ListedStory;
  cover: DrawnCoverChoice;
  /** False on one's own profile and for a visitor: a writer doesn't follow their own story. */
  showsFollow: boolean;
}

/** A week: "chapter 15 out …" shows only for a chapter this recent. */
const recentChapterMilliseconds = 7 * 24 * 60 * 60 * 1000;

/**
 * "chapter 15 out 2 hours ago", or null when the story isn't ongoing or its last chapter is older
 * than a week.
 *
 * @param story - the story
 * @param language - the page's language
 * @returns the words or null
 */
function useChapterOutWords(story: ListedStory, language: string): string | null {
  const { t } = usePeopleTranslation();
  // The moment the row first drew, read once (a render must not read the clock itself).
  const [now] = useState(() => Date.now());
  const lastOut = story.lastChapterPublishedAt;
  if (story.completionStatus !== 'ongoing' || lastOut === null) return null;
  if (now - new Date(lastOut).getTime() > recentChapterMilliseconds) return null;
  return t('stories.chapterOut', { number: story.chapterCount, when: timeAgo(lastOut, language) });
}

/**
 * The meta line's facts, in the board's order.
 *
 * @param story - the story
 * @returns the facts
 */
function useStoryFacts(story: ListedStory): MetaFact[] {
  const { t, i18n } = usePeopleTranslation();
  const { t: tWriting } = useTranslation('writing');
  const chapterOut = useChapterOutWords(story, i18n.language);
  const facts: MetaFact[] = [
    { text: tWriting(`status.${story.completionStatus}`), kind: 'state' },
    { text: tWriting(`categories.${story.categorySlug}`, { defaultValue: story.categorySlug }) },
    { text: t('profile.storyMeta', { count: story.chapterCount }) },
  ];
  // Reads are counted for public lists only; the line leaves them out when they aren't given.
  if (story.reads !== undefined && story.reads !== null) {
    const shown = new Intl.NumberFormat(i18n.language, { notation: 'compact' }).format(story.reads);
    facts.push({ text: t('stories.reads', { count: story.reads, shown }) });
  }
  if (chapterOut !== null) facts.push({ text: chapterOut });
  return facts;
}

/**
 * Renders one row: cover, title, meta line, blurb and Follow.
 *
 * @param props.story - the story, from the writer's list
 * @param props.cover - the drawn cover worked out with its neighbours
 * @param props.showsFollow - whether to draw Follow
 * @returns the list item
 */
export function ProfileStoryRow({ story, cover, showsFollow }: ProfileStoryRowProps) {
  const facts = useStoryFacts(story);
  return (
    <li className="flex items-start gap-6 border-b border-border px-1 py-5">
      <StoryCoverArt
        story={story}
        className="w-24 shrink-0"
        drawn={
          <DrawnCover
            title={story.title}
            choice={cover}
            size="tile"
            isDecorative
            className="w-24 shrink-0"
          />
        }
      />
      <div className="flex min-w-0 flex-1 flex-col gap-1">
        <h3 className="m-0 type-subheading break-words">
          <Link to={`/s/${encodeURIComponent(story.slug)}`} className="text-link underline">
            {story.title}
          </Link>
        </h3>
        <MetaLine facts={facts} />
        {story.blurb !== '' && (
          <p className="m-0 mt-1 type-body break-words text-ink">{story.blurb}</p>
        )}
      </div>
      {showsFollow && (
        <div className="shrink-0">
          <FollowButton
            target={{ kind: 'story', slug: story.slug }}
            targetLabel={story.title}
            size="small"
            showPlus
            isShortLabel
          />
        </div>
      )}
    </li>
  );
}
