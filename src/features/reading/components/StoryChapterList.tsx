/**
 * StoryChapterList: the chapters on the story page (story S1-E3-03; redrawn to board R8-StoryPage
 * in S1-E20-13).
 *
 * The heading "Chapters", a meta line
 * only when there is something to say about what comes ("4 of 6 in English" while a later
 * language edition is behind, TRANSLATE-1b; "Next chapter Thursday", CALM-6), then one row per
 * chapter (StoryChapterRow): the number, the title and, on the right, a tick for a chapter read,
 * how far in for the reader's chapter, or "New". A long list folds (lib/chapterFolding.ts): a
 * reader with a place sees the first two and the last three chapters, with one fold row between
 * ("Chapters 3 to 12 · Read · Show 10"), and their own chapter always stays in sight; anyone else
 * sees the first eight and the button "Show 21 chapters" under them. Open, the button under the
 * list says "Show fewer chapters". Every chapter's link stays in the page while it is folded, for
 * search engines and for the browser's own search. Readers see only
 * published chapters; the owner's preview also lists drafts and scheduled chapters, in words.
 * Who uses it: StoryChapters. What it calls: useStoryLibraryState → story_library_state(), the same
 * place "Continue chapter n" uses.
 */
import { useEffect, useRef, useState, type RefObject } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import type { StoryPlace } from '@/features/library/api/library';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';

import type { EditionFacts } from '../api/editions';
import type { NextChapter } from '../api/chapter';
import type { StoryPageChapter } from '../api/storyPage';
import { chapterFolds, type ChapterFold } from '../lib/chapterFolding';
import { nextChapterText } from '../lib/chapterPlace';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';

import { ChapterFoldRow, StoryChapterRow, type ChapterRowState } from './StoryChapterRow';

/** What the list needs to know about a story in several languages (TRANSLATE-1b). */
export interface ChapterListEdition {
  languageCode: string;
  facts: EditionFacts;
}

/** The share of a chapter after which the next one is the one to read (board B01: 93% → 15). */
const NEARLY_FINISHED_PERCENT = 90;

/**
 * The meta line under the heading: how far a later language edition is, and when the next
 * chapter comes. Empty for most stories.
 *
 * @returns the facts
 */
function useHeadingFacts(edition: ChapterListEdition | null, nextChapter: NextChapter | null) {
  const { t, i18n } = useTranslation('reading');
  const { t: editionsText } = useEditionsTranslation();
  const facts: MetaFact[] = [];
  if (edition !== null && edition.facts.chaptersHere < edition.facts.chaptersInStory) {
    facts.push({
      text: editionsText('chaptersIn', {
        count: edition.facts.chaptersHere,
        total: edition.facts.chaptersInStory,
        language: languageNameIn(edition.languageCode, i18n.language),
      }),
    });
  }
  const nextLine = nextChapterText(t, nextChapter, i18n.language, new Date());
  if (nextLine !== null) facts.push({ text: nextLine });
  return facts;
}

/**
 * Where each row stands for the reader, by position: read before their place, their place, or
 * unread after it (and for anyone without a place).
 *
 * @param chapters - the listed chapters
 * @param place - the reader's place, or null
 * @returns the state of each position
 */
function rowStates(chapters: StoryPageChapter[], place: StoryPlace | null): ChapterRowState[] {
  const placeIndex = chapters.findIndex((chapter) => chapter.code === place?.chapterCode);
  return chapters.map((_, index) => {
    if (placeIndex < 0 || index > placeIndex) return 'unread';
    return index === placeIndex ? 'place' : 'read';
  });
}

/**
 * The chapter drawn on the hero fill: the next chapter once the reader is nearly through theirs,
 * otherwise their own chapter; none without a place.
 *
 * @returns the chapter's code, or null
 */
function currentChapterCode(chapters: StoryPageChapter[], place: StoryPlace | null): string | null {
  if (place === null) return null;
  const isNearlyDone = place.percent >= NEARLY_FINISHED_PERCENT && place.nextCode !== null;
  const code = isNearlyDone ? place.nextCode : place.chapterCode;
  return chapters.some((chapter) => chapter.code === code) ? code : null;
}

/**
 * The fold, if any, that starts at a position.
 *
 * @returns the fold, or undefined
 */
function foldStartingAt(folds: ChapterFold[], index: number): ChapterFold | undefined {
  return folds.find((fold) => fold.fromIndex === index);
}

/** The list's id, which its buttons name as what they open. */
const LIST_ID = 'story-chapter-rows';

/** The folding of one list: what is hidden, and how it opens and closes. */
interface ChapterFolding {
  /** What is hidden now; empty while the list is open. */
  folds: ChapterFold[];
  /** True when the list is long enough to fold. */
  hasFolds: boolean;
  /** True for a reader with a place, whose folds have a row of their own in the list. */
  hasFoldRow: boolean;
  isOpen: boolean;
  /** Opens or closes the whole list. */
  toggle: () => void;
  /** Opens the list from a fold row and moves the focus to the first chapter that appears. */
  openAt: (index: number) => void;
  listRef: RefObject<HTMLOListElement | null>;
}

/**
 * Keeps the list's folds and its open state.
 *
 * @param chapters - the listed chapters
 * @param place - the reader's place, or null
 * @returns the folding
 */
function useChapterFolds(chapters: StoryPageChapter[], place: StoryPlace | null): ChapterFolding {
  const [isOpen, setIsOpen] = useState(false);
  const [openedAt, setOpenedAt] = useState<number | null>(null);
  const listRef = useRef<HTMLOListElement>(null);
  const codes = chapters.map((chapter) => chapter.code);
  const closedFolds = chapterFolds(codes, place?.chapterCode ?? null);
  // The fold row goes away when it is pressed, so the focus moves on to the chapter in its place
  // (WCAG 2.2, 2.4.3); otherwise a keyboard would start again at the top of the page.
  useEffect(() => {
    if (openedAt === null) return;
    listRef.current?.children[openedAt]?.querySelector('a')?.focus();
  }, [openedAt]);
  return {
    folds: isOpen ? [] : closedFolds,
    hasFolds: closedFolds.length > 0,
    hasFoldRow: place !== null && codes.includes(place.chapterCode),
    isOpen,
    toggle: () => {
      setIsOpen((wasOpen) => !wasOpen);
      setOpenedAt(null);
    },
    openAt: (index) => {
      setIsOpen(true);
      setOpenedAt(index);
    },
    listRef,
  };
}

/**
 * The button under the list: "Show 21 chapters" for a reader without a place, and "Show fewer
 * chapters" once the list is open. A reader with a place opens the list at its fold row instead.
 *
 * @returns the button, or nothing while the fold row is there
 */
function ListToggle(props: { chapterCount: number; unit: ChapterUnit; folding: ChapterFolding }) {
  const { chapterCount, unit, folding } = props;
  const { t } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  if (folding.hasFoldRow && !folding.isOpen) return null;
  const countKey = unit === 'poem' ? 'storyPage.poemCountFact' : 'storyPage.chapterCount';
  return (
    <div className="pt-4">
      <Button
        variant="secondary"
        aria-expanded={folding.isOpen}
        aria-controls={LIST_ID}
        onClick={folding.toggle}
      >
        {folding.isOpen
          ? t('storyPage.showFewerChapters')
          : pageText('show', { what: t(countKey, { count: chapterCount }) })}
      </Button>
    </div>
  );
}

/**
 * Renders the list.
 *
 * @returns the section
 */
export function StoryChapterList({
  chapters,
  isOwner,
  storySlug,
  edition = null,
  nextChapter = null,
  unit = 'chapter',
}: {
  chapters: StoryPageChapter[];
  isOwner: boolean;
  storySlug: string;
  edition?: ChapterListEdition | null;
  nextChapter?: NextChapter | null;
  /** "poem" in a Poetry story: the heading says "Poems" (board B19). */
  unit?: ChapterUnit;
}) {
  const { t } = useTranslation('reading');
  // Step 1: the reader's latest place in the story; null signed out or before they read.
  const place = useStoryLibraryState(storySlug).state?.place ?? null;
  const headingFacts = useHeadingFacts(edition, nextChapter);
  // Step 2: what folds while the list is closed.
  const folding = useChapterFolds(chapters, place);
  return (
    <section aria-labelledby="story-chapters-heading" className="flex flex-col gap-1">
      <h2 id="story-chapters-heading" className="m-0 type-h2 text-ink-heading">
        {t('storyPage.chaptersHeading', unitContext(unit))}
      </h2>
      <MetaLine facts={headingFacts} />
      {chapters.length === 0 && isOwner && (
        <p className="m-0 type-body text-ink-muted">{t('storyPage.noChaptersOwner')}</p>
      )}
      {/* Step 3: the rows, and the button under them. */}
      <ChapterRows
        chapters={chapters}
        storySlug={storySlug}
        place={place}
        edition={edition}
        folding={folding}
        unit={unit}
      />
      {folding.hasFolds && (
        <ListToggle chapterCount={chapters.length} unit={unit} folding={folding} />
      )}
    </section>
  );
}

/**
 * The rows. A folded row stays in the page (hidden), so the list keeps its order.
 *
 * @returns the list
 */
function ChapterRows(props: {
  chapters: StoryPageChapter[];
  storySlug: string;
  place: StoryPlace | null;
  edition: ChapterListEdition | null;
  folding: ChapterFolding;
  unit: ChapterUnit;
}) {
  const { chapters, storySlug, place, edition, folding, unit } = props;
  const { folds, hasFoldRow, listRef, openAt } = folding;
  const states = rowStates(chapters, place);
  const currentCode = currentChapterCode(chapters, place);
  return (
    <ol id={LIST_ID} ref={listRef} className="m-0 list-none p-0">
      {chapters.map((chapter, index) => (
        <ChapterWithFold
          key={chapter.code}
          fold={hasFoldRow ? foldStartingAt(folds, index) : undefined}
          chapters={chapters}
          states={states}
          onOpen={() => openAt(index)}
          unit={unit}
          row={{
            chapter,
            storySlug,
            place,
            state: states[index] ?? 'unread',
            isCurrent: chapter.code === currentCode,
            originalLanguage: edition?.facts.originalLanguage ?? null,
            isFolded: folds.some((each) => index >= each.fromIndex && index <= each.toIndex),
          }}
        />
      ))}
    </ol>
  );
}

/**
 * One chapter's row, after the fold row when a fold starts at it.
 *
 * @returns the fold row (if any) and the chapter's row
 */
function ChapterWithFold(props: {
  fold: ChapterFold | undefined;
  chapters: StoryPageChapter[];
  states: ChapterRowState[];
  onOpen: () => void;
  row: Parameters<typeof StoryChapterRow>[0];
  unit: ChapterUnit;
}) {
  const { fold, chapters, states, onOpen, row, unit } = props;
  if (fold === undefined) return <StoryChapterRow {...row} />;
  const first = chapters[fold.fromIndex];
  const last = chapters[fold.toIndex];
  return (
    <>
      <ChapterFoldRow
        from={first?.kindNumber ?? first?.number ?? 0}
        to={last?.kindNumber ?? last?.number ?? 0}
        count={fold.toIndex - fold.fromIndex + 1}
        isRead={states[fold.toIndex] === 'read'}
        onOpen={onOpen}
        unit={unit}
      />
      <StoryChapterRow {...row} />
    </>
  );
}
