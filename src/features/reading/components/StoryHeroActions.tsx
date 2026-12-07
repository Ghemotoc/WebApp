/**
 * StoryHeroActions: the right-hand column of the story page's hero (NEWLOOK-5a; board B01
 * `.shero .acts`): the 52 px main button ("Start reading", "Continue chapter 14" or "Read again"),
 * the reader's thread under it (a 4 px bar and "Chapter 14 · 93% · 1 min left"), then "Add to
 * library", "Follow story" and, once finished, "Tell the writer you finished it".
 *
 * Follow story (StoryFollowButton) is drawn on board B01 since canvas Version 35 (Robert, 6 Dec
 * 2026, 07:49 UTC): under Add to library, only while the story is Ongoing and never on a classic.
 * The story's own Like is
 * not on B01 either: board B02 draws it in the reader, so it stays here as a quiet button only
 * until NEWLOOK-5b moves it there (docs/board-fixes.md, "B01 Like"). In a country where the story is hidden the
 * column says "Sorry, this book isn't available in your country" with Share alone (COUNTRY-3).
 * Who shows it: StoryHero. What it calls: StoryReadButton, StoryLibraryButton, StoryFinishedThanks
 * (useStoryLibraryState → story_library_state()), StoryLikeButton, StoryFollowButton,
 * StoryShareButton.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import {
  StoryFinishedThanks,
  StoryLibraryButton,
  StoryReadButton,
} from '@/features/library/components/StoryReadingActions';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';
import { chapterPhrase, chapterUnitOf, unitContext } from '@/lib/chapter-kinds';

import type { StoryPageData } from '../api/storyPage';
import { sharedStoryOf } from '../lib/sharedStoryOf';
import { StoryFollowButton } from './StoryFollowButton';
import { StoryLikeButton } from './StoryLikeButton';
import { minutesLeft } from '../lib/readingTimeLeft';

/** Board B01's reading speed for "1 min left": 200 words a minute, as the reader counts it. */
const WORDS_PER_MINUTE = 200;

/**
 * The reader's thread under the main button: the bar and "Chapter 14 · 93% · 1 min left". Only for
 * a reader with a place who hasn't finished the story.
 *
 * @returns the bar and the line, or nothing
 */
function ReadingThread({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { state } = useStoryLibraryState(story.slug);
  const place = state?.place ?? null;
  if (place === null || state?.shelf === 'finished') return null;
  // Step 1: the minutes left in that chapter, from its word count where the page has it.
  const words = story.chapters.find((chapter) => chapter.code === place.chapterCode)?.wordCount;
  const minutes =
    words === null || words === undefined
      ? null
      : minutesLeft(Math.max(1, Math.ceil(words / WORDS_PER_MINUTE)), place.percent);
  // Step 2: the line, the chapter's name first ("Chapter 14" or "Prologue").
  const chapterName = chapterPhrase(
    t,
    place.kindPlace,
    { numbered: 'storyPage.threadChapter', named: 'storyPage.threadChapterNamed' },
    unitContext(chapterUnitOf(story.categorySlug)),
  );
  const parts = [chapterName, t('storyPage.placePercent', { percent: place.percent })];
  if (minutes !== null) parts.push(t('reader.minutesLeft', { count: minutes }));
  return (
    <div className="mt-1 grid gap-2">
      <div
        role="img"
        aria-label={t('storyPage.threadBarLabel', { percent: place.percent })}
        className="h-1 overflow-hidden rounded-full bg-border"
      >
        <div className="h-1 bg-link" style={{ width: `${place.percent}%` }} />
      </div>
      <p className="m-0 type-meta text-ink-muted">{parts.join(' · ')}</p>
    </div>
  );
}

/**
 * A member's quiet buttons under the thread.
 *
 * @returns the buttons
 */
function MemberButtons({ story }: { story: StoryPageData }) {
  return (
    <>
      <StoryLibraryButton storySlug={story.slug} />
      {/* Until NEWLOOK-5b, when the Like moves into the reader (board B02). */}
      {story.isPublic && <StoryLikeButton storySlug={story.slug} />}
      {/* Board B01 (Version 35): Follow story only while the story is Ongoing, never a classic. */}
      {story.isPublic &&
        story.completionStatus === 'ongoing' &&
        story.writer.classicAuthor === null && (
          <StoryFollowButton storySlug={story.slug} storyTitle={story.title} />
        )}
      <StoryFinishedThanks storySlug={story.slug} />
    </>
  );
}

/**
 * Renders the column.
 *
 * @returns the buttons, or the notice where the story is hidden
 */
export function StoryHeroActions({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { userId } = useSession();
  // COUNTRY-3: hidden in the reader's country, the page opens but nothing here reads it.
  if (story.unavailableHere) {
    return (
      <div className="flex flex-col gap-3">
        <Notice tone="info">{t('unavailableHere.title')}</Notice>
        <StoryShareButton story={sharedStoryOf(story)} />
      </div>
    );
  }
  const isReader = !story.isOwner;
  const firstChapterCode =
    story.chapters.find((chapter) => chapter.status === 'published')?.code ?? null;
  return (
    <div className="flex flex-col items-stretch gap-2 min-[1200px]:min-w-[200px]">
      {isReader && (
        <StoryReadButton
          storySlug={story.slug}
          firstChapterCode={firstChapterCode}
          isHero
          unit={chapterUnitOf(story.categorySlug)}
        />
      )}
      {isReader && <ReadingThread story={story} />}
      {isReader && userId !== null && <MemberButtons story={story} />}
    </div>
  );
}
