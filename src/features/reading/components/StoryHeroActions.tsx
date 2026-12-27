/**
 * StoryHeroActions: the right-hand column of the story page's hero (NEWLOOK-5a; board B01
 * `.shero .acts`): the 52 px main button ("Start reading", "Continue chapter 14" or "Read again"),
 * the reader's thread under it (a 4 px bar and "Chapter 14 · 93% · 1 min left"), then "Add to
 * library", "Follow story" and, once finished, "Thank the writer".
 *
 * Follow story (StoryFollowButton) is drawn on board B01 since canvas Version 35 (Robert, 6 Dec
 * 2026, 07:49 UTC): under Add to library, only while the story is Ongoing and never on a classic.
 * The story's own Like is
 * not on B01 either: board B02 draws it in the reader, so it stays here as a quiet button only
 * until NEWLOOK-5b moves it there (docs/board-fixes.md, "B01 Like"). In a country where the story is hidden the
 * column says "Sorry, this book isn't available in your country" with Share alone (COUNTRY-3).
 * Who shows it: StoryHero. What it calls: StoryReadButton, StoryLibraryButton, StoryFinishedThanks
 * (useStoryLibraryState → story_library_state()), StoryLikeButton, StoryFollowButton,
 * StoryShareButton, and ClassicDownloadButton on a classic (S1-E5-31).
 *
 * A visitor (no account, or not logged in) sees the same Add to library and Follow story buttons as
 * links to the log-in page, with "Log in to follow, like or save." under them (board B01 notes,
 * "Visitors see Log in to follow, like or save."; AUDIT-2, 12 Dec 2026). After logging in they
 * come back to this story (`next`, checked by pathAfterSignIn).
 */
import { lazy, Suspense, useId } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import {
  StoryFinishedThanks,
  StoryLibraryButton,
  StoryReadButton,
} from '@/features/library/components/StoryReadingActions';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { useLibraryTranslation } from '@/features/library/registerLibraryTranslations';
import { usePeopleTranslation } from '@/features/people/registerPeopleTranslations';
import { StoryShareButton } from '@/features/sharing/components/StoryShareButton';
import { chapterPhrase, chapterUnitOf, unitContext } from '@/lib/chapter-kinds';

import type { StoryPageChapter, StoryPageData } from '../api/storyPage';
import { cookbookKind, isLaidOutChapter } from '../lib/cookbookContents';
import { sharedStoryOf } from '../lib/sharedStoryOf';
import { StoryFollowButton } from './StoryFollowButton';
import { StoryLikeButton } from './StoryLikeButton';
import { minutesLeft } from '../lib/readingTimeLeft';

// COOK-4d (board K05 hero): a cookbook's "Start cooking" and "Print the book" travel in the recipe
// chunk with their words, so other books never download them.
const CookbookReadButton = lazy(() => import('../recipe/CookbookReadButton'));
const PrintBookButton = lazy(() => import('../recipe/PrintBookButton'));
// S1-E5-31 (boards B29, B29b): a classic's Download loads only on a classic's page.
const ClassicDownloadButton = lazy(
  () => import('@/features/classic-download/components/ClassicDownloadButton'),
);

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
 * A classic's Download button (S1-E5-31), for members and visitors alike; it draws nothing when the
 * book may not be downloaded. Never on a member's story.
 *
 * @returns the button's place, or nothing
 */
function ClassicDownload({ story }: { story: StoryPageData }) {
  if (story.writer.classicAuthor === null) return null;
  return (
    <Suspense fallback={null}>
      <ClassicDownloadButton story={story} />
    </Suspense>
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
      {offersFollowStory(story) && (
        <StoryFollowButton storySlug={story.slug} storyTitle={story.title} />
      )}
      <StoryFinishedThanks storySlug={story.slug} />
      <ClassicDownload story={story} />
    </>
  );
}

/**
 * Whether the story offers Follow story: public, Ongoing and not a classic (board B01, Version 35).
 *
 * @param story - the story page's data
 * @returns true when the button belongs on the page
 */
function offersFollowStory(story: StoryPageData): boolean {
  return (
    story.isPublic && story.completionStatus === 'ongoing' && story.writer.classicAuthor === null
  );
}

/**
 * A visitor's buttons: Add to library and Follow story lead to the log-in page and back, with the
 * board's line under them saying why.
 *
 * @returns the two links and the line
 */
function VisitorButtons({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { t: tLibrary } = useLibraryTranslation();
  const { t: tPeople } = usePeopleTranslation();
  const location = useLocation();
  const promptId = useId();
  // Step 1: the log-in page, told to come back to this story afterwards.
  const here = `${location.pathname}${location.search}`;
  const signInPath = `/sign-in?next=${encodeURIComponent(here)}`;
  const linkLook = buttonClassName({ variant: 'secondary' }, 'w-full');
  // Step 2: the same quiet buttons a member sees, each described by the line under them.
  return (
    <>
      <Link to={signInPath} className={linkLook} aria-describedby={promptId}>
        {tLibrary('button.addToLibrary')}
      </Link>
      {offersFollowStory(story) && (
        <Link to={signInPath} className={linkLook} aria-describedby={promptId}>
          {tPeople('follow.followStory')}
        </Link>
      )}
      <ClassicDownload story={story} />
      <p id={promptId} className="m-0 type-meta text-ink-muted">
        {t('storyPage.visitorPrompt')}
      </p>
    </>
  );
}

/**
 * The main button: "Start cooking" to the first recipe in a book of recipes (COOK-4d, board K05),
 * otherwise the usual start, continue or read again from the first published chapter.
 *
 * @returns the main button
 */
function MainReadButton({ story }: { story: StoryPageData }) {
  const unit = chapterUnitOf(story.categorySlug);
  const firstOf = (fits: (chapter: StoryPageChapter) => boolean) =>
    story.chapters.find((chapter) => chapter.status === 'published' && fits(chapter))?.code ?? null;
  const usual = (
    <StoryReadButton
      storySlug={story.slug}
      firstChapterCode={firstOf(() => true)}
      isHero
      unit={unit}
    />
  );
  if (cookbookKind(story.chapters) !== 'recipes') return usual;
  return (
    <Suspense fallback={usual}>
      <CookbookReadButton
        storySlug={story.slug}
        firstRecipeCode={firstOf((chapter) => chapter.layout === 'recipe')}
        unit={unit}
      />
    </Suspense>
  );
}

/**
 * What a reader (anyone but the writer) sees: the main button, their thread, then a member's
 * buttons (with Print the book in a cookbook, COOK-4d) or, once the session is known to be
 * empty, a visitor's.
 *
 * @returns the reader's part of the column
 */
function ReaderActions({
  story,
  userId,
  isKnown,
}: {
  story: StoryPageData;
  userId: string | null;
  isKnown: boolean;
}) {
  const printableCount = story.chapters.filter(isLaidOutChapter).length;
  return (
    <>
      <MainReadButton story={story} />
      <ReadingThread story={story} />
      {userId !== null && <MemberButtons story={story} />}
      {userId !== null && cookbookKind(story.chapters) !== null && (
        <Suspense fallback={null}>
          <PrintBookButton storySlug={story.slug} chapterCount={printableCount} />
        </Suspense>
      )}
      {isKnown && userId === null && <VisitorButtons story={story} />}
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
  const { userId, isKnown } = useSession();
  // COUNTRY-3: hidden in the reader's country, the page opens but nothing here reads it.
  if (story.unavailableHere) {
    return (
      <div className="flex flex-col gap-3">
        <Notice tone="info">{t('unavailableHere.title')}</Notice>
        <StoryShareButton story={sharedStoryOf(story)} />
      </div>
    );
  }
  return (
    <div className="flex flex-col items-stretch gap-2 min-[1200px]:min-w-[200px]">
      {!story.isOwner && <ReaderActions story={story} userId={userId} isKnown={isKnown} />}
    </div>
  );
}
