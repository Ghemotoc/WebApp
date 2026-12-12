/**
 * StoryChapterList: the chapters on the story page (story S1-E3-03; redrawn to board B01 in
 * NEWLOOK-5a, the aside of `.scols`).
 *
 * A heading row, "Chapters" with "View 15" at its right (it opens every folded row), a meta line
 * only when there is something to say about what comes ("4 of 6 in English" while a later
 * language edition is behind, TRANSLATE-1b; "Next chapter Thursday", CALM-6), then one row per
 * chapter (StoryChapterRow): the number, the title and, on the right, a tick for a chapter read,
 * how far in for the reader's chapter, or "New". Long stories fold to the first two and the last
 * three chapters, with one fold row between ("Chapters 3 to 12 · Read · Show 10";
 * lib/chapterFolding.ts); the reader's own chapter always stays in sight. Readers see only
 * published chapters; the owner's preview also lists drafts and scheduled chapters, in words.
 * Who uses it: StoryPage. What it calls: useStoryLibraryState → story_library_state(), the same
 * place "Continue chapter n" uses.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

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

/**
 * The heading row (kit `.h2row`): "Chapters", and "View 15" opening the folded rows (or "Show
 * fewer chapters" closing them again).
 *
 * @returns the row
 */
function ChapterListHeading(props: {
  chapterCount: number;
  unit: ChapterUnit;
  hasFolds: boolean;
  isOpen: boolean;
  onToggle: () => void;
}) {
  const { t } = useTranslation('reading');
  return (
    <div className="flex items-baseline justify-between gap-4">
      <h2 id="story-chapters-heading" className="m-0 type-h2 text-ink-heading">
        {t('storyPage.chaptersHeading', unitContext(props.unit))}
      </h2>
      {props.hasFolds && (
        <button
          type="button"
          aria-expanded={props.isOpen}
          aria-controls="story-chapter-rows"
          onClick={props.onToggle}
          className="hit-target type-meta font-semibold text-link underline underline-offset-[3px]"
        >
          {props.isOpen
            ? t('storyPage.showFewerChapters')
            : t('storyPage.viewChapters', { value: props.chapterCount })}
        </button>
      )}
    </div>
  );
}

/**
 * What folds while the list is closed, whether anything can fold at all, and the open state.
 *
 * @returns the folds, hasFolds, isOpen and the setter
 */
function useChapterFolds(chapters: StoryPageChapter[], place: StoryPlace | null) {
  const [isOpen, setIsOpen] = useState(false);
  const codes = chapters.map((chapter) => chapter.code);
  // The toggle shows whenever the story is long enough to fold, wherever the reader is.
  const hasFolds = chapterFolds(codes, null).length > 0;
  const folds = isOpen ? [] : chapterFolds(codes, place?.chapterCode ?? null);
  return { folds, hasFolds, isOpen, setIsOpen };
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
  // Step 2: what folds while the list is closed, and where each row stands.
  const { folds, hasFolds, isOpen, setIsOpen } = useChapterFolds(chapters, place);
  const states = rowStates(chapters, place);
  const currentCode = currentChapterCode(chapters, place);
  const originalLanguage = edition?.facts.originalLanguage ?? null;
  return (
    <section aria-labelledby="story-chapters-heading" className="flex flex-col gap-1">
      <ChapterListHeading
        chapterCount={chapters.length}
        unit={unit}
        hasFolds={hasFolds}
        isOpen={isOpen}
        onToggle={() => setIsOpen((wasOpen) => !wasOpen)}
      />
      <MetaLine facts={headingFacts} />
      {chapters.length === 0 && isOwner && (
        <p className="m-0 type-body text-ink-muted">{t('storyPage.noChaptersOwner')}</p>
      )}
      {/* Step 3: the rows; a folded row stays in the page (hidden) so the list keeps its order. */}
      <ol id="story-chapter-rows" className="m-0 list-none p-0">
        {chapters.map((chapter, index) => (
          <ChapterWithFold
            key={chapter.code}
            fold={foldStartingAt(folds, index)}
            chapters={chapters}
            states={states}
            onOpen={() => setIsOpen(true)}
            unit={unit}
            row={{
              chapter,
              storySlug,
              place,
              state: states[index] ?? 'unread',
              isCurrent: chapter.code === currentCode,
              originalLanguage,
              isFolded: folds.some((each) => index >= each.fromIndex && index <= each.toIndex),
            }}
          />
        ))}
      </ol>
    </section>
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
