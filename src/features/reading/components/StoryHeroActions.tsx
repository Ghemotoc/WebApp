/**
 * StoryHeroActions: what a reader can do with a story, at the right of the story page's band
 * (S1-E20-13, board R8-StoryPage; approved by Robert, 31 Dec 2026).
 *
 * Top to bottom: the page's one raspberry button ("Start reading", "Continue chapter 14" or "Read
 * again"). A reader with a place sees it on a white card with that place: "Chapter 14 · What the
 * salt keeps", a bar and "93% read · 1 min left". Then the quiet buttons: Add to library, Follow
 * story (only while the story is Ongoing, never on a classic), Like, once finished "Thank the
 * writer", and a classic's Download. Last, Share, Report and Block as small links.
 * The writer of the story sees only Share. In a country where the story is hidden the column says
 * "Sorry, this book isn't available in your country" in place of the buttons (COUNTRY-3).
 * The story's own Like stays here until it moves into the reader (board B02,
 * docs/board-fixes.md, "B01 Like").
 * Who shows it: StoryHero. What it calls: StoryReadButton, StoryLibraryButton, StoryFinishedThanks
 * (useStoryLibraryState → story_library_state()), StoryLikeButton, StoryFollowButton,
 * StorySmallLinks, and ClassicDownloadButton on a classic (S1-E5-31).
 *
 * A visitor (no account, or not logged in) sees the same Add to library and Follow story buttons as
 * links to the log-in page, with "Log in to follow, like or save." under them (board B01 notes,
 * "Visitors see Log in to follow, like or save."; AUDIT-2, 12 Dec 2026). After logging in they
 * come back to this story (`next`, checked by pathAfterSignIn).
 */
import { lazy, Suspense, useId, type ReactNode } from 'react';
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
import { chapterPhrase, chapterUnitOf, unitContext } from '@/lib/chapter-kinds';

import type { StoryPageChapter, StoryPageData } from '../api/storyPage';
import { cookbookKind, isLaidOutChapter } from '../lib/cookbookContents';
import { StoryFollowButton } from './StoryFollowButton';
import { StoryLikeButton } from './StoryLikeButton';
import { StorySmallLinks } from './StorySmallLinks';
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

/** The quiet buttons: side by side where their words fit, under each other where they don't. */
const QUIET_BUTTONS = 'flex flex-wrap gap-2 *:flex-auto';

/**
 * How long the rest of a chapter takes to read.
 *
 * @param chapter - the chapter the reader stopped in, if the page has it
 * @param percent - how far in they are
 * @returns the minutes, or null while the chapter has no word count
 */
function minutesLeftIn(chapter: StoryPageChapter | undefined, percent: number): number | null {
  const words = chapter?.wordCount ?? null;
  if (words === null) return null;
  return minutesLeft(Math.max(1, Math.ceil(words / WORDS_PER_MINUTE)), percent);
}

/**
 * The white card of a reader with a place: the chapter they stopped in, a bar, "93% read · 1 min
 * left" and the main button. Anyone else (a new reader, a visitor, somebody who finished) sees the
 * button alone.
 *
 * @param props.children - the main button
 * @returns the card with the button, or the button
 */
function ReadingPlaceCard({ story, children }: { story: StoryPageData; children: ReactNode }) {
  const { t } = useTranslation('reading');
  const { state } = useStoryLibraryState(story.slug);
  const place = state?.place ?? null;
  if (place === null || state?.shelf === 'finished') return children;
  // Step 1: the chapter's name ("Chapter 14" or "Prologue"), then its title when it has one.
  const chapter = story.chapters.find((each) => each.code === place.chapterCode);
  const name = chapterPhrase(
    t,
    place.kindPlace,
    { numbered: 'storyPage.threadChapter', named: 'storyPage.threadChapterNamed' },
    unitContext(chapterUnitOf(story.categorySlug)),
  );
  const hasTitle = chapter !== undefined && chapter.title.trim() !== '';
  const heading = hasTitle ? `${name} · ${chapter.title}` : name;
  // Step 2: how far in, and the minutes left where the chapter has a word count.
  const facts = [t('storyPage.threadBarLabel', { percent: place.percent })];
  const minutes = minutesLeftIn(chapter, place.percent);
  if (minutes !== null) facts.push(t('reader.minutesLeft', { count: minutes }));
  return (
    <div className="flex min-w-0 flex-col gap-3 rounded-card border border-hero-line bg-paper p-5">
      <p className="m-0 type-label font-semibold wrap-anywhere text-ink">{heading}</p>
      {/* The line under the bar says the same in words, so the bar is for the eye only. */}
      <div aria-hidden="true" className="h-1 overflow-hidden rounded-full bg-border">
        <div className="h-1 bg-link" style={{ width: `${place.percent}%` }} />
      </div>
      <p className="m-0 type-meta text-ink-muted">{facts.join(' · ')}</p>
      {children}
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
 * A member's quiet buttons under the main one.
 *
 * @returns the buttons
 */
function MemberButtons({ story }: { story: StoryPageData }) {
  return (
    <div className={QUIET_BUTTONS}>
      <StoryLibraryButton storySlug={story.slug} />
      {/* Board B01 (Version 35): Follow story only while the story is Ongoing, never a classic. */}
      {offersFollowStory(story) && (
        <StoryFollowButton storySlug={story.slug} storyTitle={story.title} />
      )}
      {/* Until NEWLOOK-5b, when the Like moves into the reader (board B02). */}
      {story.isPublic && <StoryLikeButton storySlug={story.slug} />}
      <StoryFinishedThanks storySlug={story.slug} />
      <ClassicDownload story={story} />
    </div>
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
  const linkLook = buttonClassName({ variant: 'secondary' });
  // Step 2: the same quiet buttons a member sees, each described by the line under them.
  return (
    <>
      <div className={QUIET_BUTTONS}>
        <Link to={signInPath} className={linkLook} aria-describedby={promptId}>
          {tLibrary('button.addToLibrary')}
        </Link>
        {offersFollowStory(story) && (
          <Link to={signInPath} className={linkLook} aria-describedby={promptId}>
            {tPeople('follow.followStory')}
          </Link>
        )}
        <ClassicDownload story={story} />
      </div>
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
 * What a reader (anyone but the writer) sees: the main button with their place, then a member's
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
      <ReadingPlaceCard story={story}>
        <MainReadButton story={story} />
      </ReadingPlaceCard>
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
 * @returns the buttons, or the notice where the story is hidden, then the small links
 */
export function StoryHeroActions({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const { userId, isKnown } = useSession();
  return (
    <div className="flex min-w-0 flex-col items-stretch gap-3">
      {/* COUNTRY-3: hidden in the reader's country, the page opens but nothing here reads it. */}
      {story.unavailableHere && <Notice tone="info">{t('unavailableHere.title')}</Notice>}
      {!story.unavailableHere && !story.isOwner && (
        <ReaderActions story={story} userId={userId} isKnown={isKnown} />
      )}
      <StorySmallLinks story={story} />
    </div>
  );
}
