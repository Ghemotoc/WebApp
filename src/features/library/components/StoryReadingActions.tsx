/**
 * StoryReadingActions: the reading parts of the story page's one action row (story S1-E4-03;
 * redrawn to board B01 in bundle 2, user story 2.1).
 *
 * - StoryReadButton, the main button: "Start reading" for a new reader, "Continue" once they have
 *   a place in the story (the chapter to carry on with, the next one when they finished theirs),
 *   and "Read again" once the story is on their Finished shelf.
 * - StoryLibraryButton, a quiet button: "Add to library", or "In library" once the story is on a
 *   Library shelf. It opens the "Add to a bookshelf" panel (AddToReadingList), which also holds
 *   the Library drop-down (Reading, Saved for later, Finished)
 *   (bundle 3, user story 3.3). A change saves at once.
 * - StoryFinishedThanks: on a story on the Finished shelf, "Tell the writer you finished it"
 *   beside the main button (FinishedThanksButton, IDEAS-1c), which turns into "Sent" once it went.
 * The story's writer sees none of them (their own story never fills their library). A signed-out
 * visitor sees only the main button.
 * Who uses it: StoryHeroActions; StoryReadButton also PublicSeriesBook, once per book (PREMIUM-2d). What it calls: useStoryLibraryState → story_library_state() and
 * set_library_shelf(), AddToReadingList and FinishedThanksButton.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { chapterPhrase, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import { libraryShelves, type LibraryShelf } from '../api/library';
import { useStoryLibraryState } from '../hooks/useStoryLibraryState';
import { AddToReadingList } from './AddToReadingList';
import { FinishedThanksButton } from './FinishedThanksButton';
import { continueAddress, continueChapterPlace } from '../lib/places';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/** The value the drop-down uses for "not in your library". */
const notInLibrary = 'none';

/** The main button's look: the one raspberry button on the page, 44 px tall (NEWLOOK-1a). */
const mainButtonClass = buttonClassName({ size: 'md' });

/** The same button, quiet, where another one is the page's main button (a series page). */
const quietButtonClass = buttonClassName({ variant: 'secondary', size: 'md' });

/** The story page hero's main button: 52 px (kit `.btn-l`, board B01, NEWLOOK-5a). */
const heroButtonClass = buttonClassName({ size: 'hero' });

/**
 * The button's accessible name when several books share one page: the visible words, then the
 * book's title, so "Start reading" buttons can be told apart (WCAG 2.5.3, 2.4.6).
 *
 * @param words - what the button says or its usual name
 * @param storyTitle - the book's title, or undefined on a story's own page
 * @returns the name, or undefined to keep the button's own
 */
function nameWithTitle(words: string, storyTitle: string | undefined): string | undefined {
  return storyTitle === undefined ? undefined : `${words}: ${storyTitle}`;
}

/**
 * Where the reader is in the story, from the library state.
 *
 * @param state - the story's library state, or null/undefined while unknown or signed out
 * @returns the place (null for a new reader) and whether it is on the Finished shelf
 */
function readingPlaceOf(state: ReturnType<typeof useStoryLibraryState>['state'] | undefined) {
  return { place: state?.place ?? null, hasFinished: state?.shelf === 'finished' };
}

/**
 * The read button's classes.
 *
 * @param isMain - false for the quiet button
 * @param isHero - true for the story page's 52 px hero button
 * @returns the classes
 */
function readButtonClass(isMain: boolean, isHero: boolean): string {
  if (isHero) return heroButtonClass;
  return isMain ? mainButtonClass : quietButtonClass;
}

/** What the main button needs. */
export interface StoryReadButtonProps {
  storySlug: string;
  /** The first chapter readers can open, or null when there is none. */
  firstChapterCode: string | null;
  /** False draws the quiet button, for a book that isn't the page's first (PREMIUM-2d). */
  isMain?: boolean;
  /** The book's title, added to the name on a page of several books (PREMIUM-2d). */
  storyTitle?: string;
  /**
   * True on the story page's hero (board B01, NEWLOOK-5a): the 52 px button, and "Continue
   * chapter 14" written out instead of "Continue".
   */
  isHero?: boolean;
  /** "poem" in a Poetry story: "Continue: poem 3" (board B19); "chapter" when left out. */
  unit?: ChapterUnit;
  /** The words for a new reader instead of "Start reading" ("Start cooking" on a cookbook, COOK-4d). */
  startWords?: string;
}

/**
 * The words a new reader's button says: the caller's own ("Start cooking") or "Start reading".
 *
 * @param startWords - the caller's words, if any
 * @param t - the library texts
 * @returns the button's words
 */
function startWordsOf(startWords: string | undefined, t: (key: string) => string): string {
  return startWords ?? t('startReading');
}

/**
 * The main button: start, continue or read again (user story 2.1).
 *
 * @returns the link, or nothing while the story has no chapter to open
 */
export function StoryReadButton({
  storySlug,
  firstChapterCode,
  isMain = true,
  storyTitle,
  isHero = false,
  unit = 'chapter',
  startWords,
}: StoryReadButtonProps) {
  const { t } = useLibraryTranslation();
  const { state } = useStoryLibraryState(storySlug);
  const { place, hasFinished } = readingPlaceOf(state);
  const className = readButtonClass(isMain, isHero);
  // Step 1: a new reader, or one who finished, starts from chapter 1.
  if (place === null || hasFinished) {
    if (firstChapterCode === null) return null;
    const words = hasFinished ? t('button.readAgain') : startWordsOf(startWords, t);
    return (
      <Link
        to={`/s/${storySlug}/${firstChapterCode}`}
        aria-label={nameWithTitle(words, storyTitle)}
        className={className}
      >
        {words}
      </Link>
    );
  }
  // Step 2: anyone else carries on where they stopped; the name says which chapter.
  const continueName = chapterPhrase(
    t,
    continueChapterPlace(place),
    { numbered: 'continueChapter', named: 'continueChapterNamed' },
    unitContext(unit),
  );
  return (
    <Link
      to={continueAddress(storySlug, place)}
      aria-label={nameWithTitle(continueName, storyTitle) ?? continueName}
      className={className}
    >
      {isHero ? continueName : t('button.continueShort')}
    </Link>
  );
}

/**
 * The Library drop-down inside the panel (Reading, Saved for later, Finished), with the note when
 * a change didn't save.
 *
 * @returns the drop-down
 */
function LibraryShelfChoice({ storySlug }: { storySlug: string }) {
  const { t } = useLibraryTranslation();
  const library = useStoryLibraryState(storySlug);
  if (library.state === null) return null;
  const options = [
    { value: notInLibrary, label: t('button.none') },
    ...libraryShelves.map((shelf) => ({ value: shelf, label: t(`shelves.${shelf}`) })),
  ];
  const choose = (value: string) => {
    const shelf: LibraryShelf | null = libraryShelves.find((name) => name === value) ?? null;
    library.changeShelf(shelf);
  };
  return (
    <div className="flex flex-col gap-2">
      <Select
        id={`library-shelf-${storySlug}`}
        label={t('button.label')}
        isLabelVisible
        options={options}
        value={library.state.shelf ?? notInLibrary}
        onChange={choose}
      />
      {library.saveFailed && <Notice tone="error">{t('button.saveFailed')}</Notice>}
    </div>
  );
}

/**
 * "Add to library" or "In library": opens the bookshelf panel (board C03), with the Library
 * drop-down under the limits.
 *
 * @returns the button, or nothing signed out or while the state loads
 */
export function StoryLibraryButton({ storySlug }: { storySlug: string }) {
  const { t } = useLibraryTranslation();
  const library = useStoryLibraryState(storySlug);
  if (!library.isSignedIn || library.state === null) return null;
  const isInLibrary = library.state.shelf !== null;
  // Board C03: a story the reader has opened is in History already, so bookshelves are extra.
  const isInHistory = library.state.shelf === 'reading' || library.state.shelf === 'finished';
  return (
    <AddToReadingList
      storySlug={storySlug}
      buttonLabel={isInLibrary ? t('button.inLibrary') : t('button.addToLibrary')}
      isPressed={isInLibrary}
      subline={isInHistory ? t('lists.add.inHistory') : null}
      panelBottom={<LibraryShelfChoice storySlug={storySlug} />}
    />
  );
}

/**
 * "Tell the writer you finished it", once the story is on the Finished shelf.
 *
 * @returns the button, or nothing
 */
export function StoryFinishedThanks({ storySlug }: { storySlug: string }) {
  const { state } = useStoryLibraryState(storySlug);
  if (state === null || state.shelf !== 'finished') return null;
  return <FinishedThanksButton storySlug={storySlug} isSent={state.thanksSent} />;
}
