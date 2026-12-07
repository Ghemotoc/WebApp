/**
 * ChapterContentsPlace: the chapter list that opens from Contents in the chapter bar (user story
 * 2.2, board B02: "Contents in the bar (the chapter list in a panel, the current chapter
 * marked)").
 *
 * It opens from 1024 px at the top of the reader's panel column, as its own box; below that in the
 * reader's bottom sheet (Reading settings open as a bar under the chapter bar since NEWLOOK-5b). Closed by default, it
 * opens from Contents, closes with ×, Escape or Contents again, and closing gives focus back to
 * Contents (WCAG 2.4.3). Opening moves focus to its heading, so the next Tab is inside it.
 * The list: every chapter a reader can open, "14. The register", each a link; the chapter being
 * read is marked with aria-current and "You are here", in words, so the mark never rests on
 * colour alone. Each row is the kit's `.chl` row (board B22): the number, the title, and a tick
 * for a chapter read, how far in for the reader's place, or the minutes to read. In the panel
 * column the whole list shows and the page scrolls, as B22 draws it; in the bottom sheet a long
 * list scrolls inside, opening with the current chapter in its middle (useCurrentInView).
 * A classic we only partly have (board B22) adds "43 of 495 parts are in the library.", the
 * "Show missing parts" switch and the missing parts greyed out in their place
 * (ReaderMissingContents); Next and Previous already skip them, as they aren't chapters.
 * Who uses it: ChapterReading (lazy, fetched on the first press). What it calls: ReaderSheet;
 * the chapters come from the story page's answer (useStoryPage → get_story_page()), which the
 * reader already reads for the chapter arrows.
 */
import { useCallback, useEffect, useRef, type RefObject } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { StoryPlace } from '@/features/library/api/library';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { cn } from '@/lib/utils';

import type { StoryPageChapter } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { minutesForWords } from '../lib/chapterEndLine';
import { chapterListTitle } from '../lib/chapterListTitle';
import {
  chapterNumberClass,
  chapterRightClass,
  chapterRowClass,
  currentChapterRowClass,
} from '../lib/chapterRowClasses';

import { chapterContentsButtonId, chapterContentsPanelId } from './ChapterContentsControl';
import { ReaderMissingContents } from './ReaderMissingContents';
import { ReaderSheet } from './ReaderSheet';
import { CloseIcon } from './ReaderIcons';
import type { ChapterRowState } from './StoryChapterRow';

/** What the place needs. */
export interface ChapterContentsPlaceProps {
  /** True in the panel column (from 1024 px); false in the bottom sheet. */
  isInSideColumn: boolean;
  /** The story's address part, for the links. */
  storySlug: string;
  /** The chapter being read, which the list marks. */
  currentCode: string;
  /** The story's chapters, or null while the story page's answer is on its way. */
  chapters: StoryPageChapter[] | null;
  /** True for a classic, whose missing parts are listed greyed out in their place (B22). */
  isClassic: boolean;
  /** Closes the panel; focus goes back to Contents here. */
  onClose: () => void;
}

/**
 * Closes the panel and gives focus back to Contents, which stays in the bar.
 *
 * @param onClose - what closes the panel
 * @returns the function to call
 */
function useCloseAndReturn(onClose: () => void) {
  return useCallback(() => {
    onClose();
    document.getElementById(chapterContentsButtonId)?.focus();
  }, [onClose]);
}

/**
 * Escape closes the panel in the panel column (the sheet does it itself, as a dialog).
 *
 * @param isActive - true in the panel column
 * @param close - closes and gives focus back
 */
function useEscapeCloses(isActive: boolean, close: () => void) {
  useEffect(() => {
    if (!isActive) return;
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key === 'Escape') close();
    }
    document.addEventListener('keydown', closeOnEscape);
    return () => document.removeEventListener('keydown', closeOnEscape);
  }, [isActive, close]);
}

/**
 * The chapters a reader can open: published ones only (the writer's own drafts and scheduled
 * chapters are on the story page's list for them, not in the reader's Contents).
 *
 * @param chapters - the story page's chapters
 * @returns the published chapters, in order
 */
function readableChapters(chapters: StoryPageChapter[]): StoryPageChapter[] {
  return chapters.filter((chapter) => chapter.status === 'published');
}

/**
 * Scrolls the list (in the sheet) or the sticky panel column (from 1024 px) so the current chapter
 * sits in its middle once the chapters are in. The page itself never moves (scrollIntoView would
 * move the chapter text too).
 *
 * @param list - the list's element
 * @param isReady - true once the chapters are drawn
 */
function useCurrentInView(list: RefObject<HTMLOListElement | null>, isReady: boolean) {
  useEffect(() => {
    const element = list.current;
    if (!isReady || element === null) return;
    // One frame later: in the bottom sheet the dialog opens in its own effect, and a list in a
    // closed dialog has no height to scroll yet.
    const frame = requestAnimationFrame(() => {
      const current = element.querySelector<HTMLElement>('[aria-current="page"]');
      if (current === null) return;
      // In the panel column the list runs whole and the sticky column scrolls instead (B22).
      const scroller = element.closest<HTMLElement>('.tmc-reader-side') ?? element;
      const currentBox = current.getBoundingClientRect();
      const scrollerBox = scroller.getBoundingClientRect();
      const offset = currentBox.top - scrollerBox.top + scroller.scrollTop;
      const middle = offset - scroller.clientHeight / 2 + currentBox.height / 2;
      scroller.scrollTo({ top: Math.max(0, middle) });
    });
    return () => cancelAnimationFrame(frame);
  }, [list, isReady]);
}

/**
 * Where each chapter stands for the reader: read before their place, their place, or not yet
 * (as on the story page's list, StoryChapterList).
 *
 * @param chapters - the chapters a reader can open, in order
 * @param place - the reader's place, or null
 * @returns each chapter's code with its state
 */
function contentsStates(
  chapters: StoryPageChapter[],
  place: StoryPlace | null,
): Map<string, ChapterRowState> {
  const placeIndex = chapters.findIndex((chapter) => chapter.code === place?.chapterCode);
  const states = new Map<string, ChapterRowState>();
  chapters.forEach((chapter, index) => {
    if (placeIndex < 0 || index > placeIndex) states.set(chapter.code, 'unread');
    else states.set(chapter.code, index === placeIndex ? 'place' : 'read');
  });
  return states;
}

/**
 * The reader's place, which marks the chapters read (a tick) and their own (how far in).
 *
 * @param storySlug - the story
 * @param chapters - the chapters a reader can open, or null while loading
 * @returns what the rows need
 */
function useContentsReader(
  storySlug: string,
  chapters: StoryPageChapter[] | null,
): ContentsRowReader {
  const place = useStoryLibraryState(storySlug).state?.place ?? null;
  return { states: contentsStates(chapters ?? [], place), place };
}

/** What one row needs to know about the reader. */
export interface ContentsRowReader {
  /** Each chapter's state for the reader. */
  states: Map<string, ChapterRowState>;
  /** The reader's place, for the percentage on their chapter. */
  place: StoryPlace | null;
}

/**
 * The right-hand part of a row (kit `.chl li .r`, board B22): a tick for a chapter read, how far
 * in for the reader's place, otherwise the minutes it takes to read.
 *
 * @returns the words or the tick
 */
function ContentsRowEnd(props: { chapter: StoryPageChapter; reader: ContentsRowReader }) {
  const { t } = useTranslation('reading');
  const { chapter, reader } = props;
  const state = reader.states.get(chapter.code) ?? 'unread';
  if (state === 'read') {
    return (
      <span className={chapterRightClass}>
        <CheckIcon size={16} aria-hidden="true" />
        <span className="sr-only">{t('storyPage.chapterRead')}</span>
      </span>
    );
  }
  if (state === 'place' && reader.place !== null) {
    return (
      <span className={chapterRightClass}>
        {t('storyPage.placePercent', { percent: reader.place.percent })}
      </span>
    );
  }
  return (
    <span className={chapterRightClass}>
      {t('reader.endLine.minutes', { count: minutesForWords(chapter.wordCount) })}
    </span>
  );
}

/**
 * One chapter's row (kit `.chl`, board B22): its number, its title as a link and the right-hand
 * part; the chapter being read sits on the hero fill with aria-current and "You are here" for
 * screen readers, so the mark never rests on colour alone.
 *
 * @returns the list item
 */
export function ContentsRow(props: {
  chapter: StoryPageChapter;
  storySlug: string;
  isCurrent: boolean;
  reader: ContentsRowReader;
  /** The number in the first column: a classic's part number, else the chapter's own number. */
  number?: number;
}) {
  const { chapter, storySlug, isCurrent, reader } = props;
  const { t } = useTranslation('reading');
  const number = props.number ?? chapter.kindNumber;
  return (
    <li className={isCurrent ? currentChapterRowClass : chapterRowClass}>
      <span className={chapterNumberClass}>{number ?? ''}</span>
      <span className="min-w-0 flex-1">
        <Link
          to={`/s/${storySlug}/${chapter.code}`}
          aria-current={isCurrent ? 'page' : undefined}
          className="break-words text-inherit no-underline hover:underline"
        >
          {chapterListTitle(chapter, t)}
          {isCurrent && <span className="sr-only">{`. ${t('contents.youAreHere')}`}</span>}
        </Link>
      </span>
      <ContentsRowEnd chapter={chapter} reader={reader} />
    </li>
  );
}

/**
 * The list's classes. In the panel column the whole list shows and the page scrolls (board B22
 * draws all 60 parts in the panel); in the bottom sheet it scrolls inside, up to 60% of the screen.
 *
 * @param isInSideColumn - true in the panel column
 * @returns the classes
 */
function contentsListClass(isInSideColumn: boolean): string {
  return cn('m-0 flex list-none flex-col p-0', !isInSideColumn && 'max-h-[60dvh] overflow-y-auto');
}

/**
 * The panel's heading row (kit `.rpanel .hd`): "Contents" and the 36 px × button.
 *
 * @returns the row
 */
function ContentsHeading(props: { titleId: string; close: () => void }) {
  const { t } = useTranslation('reading');
  return (
    <div className="flex items-center justify-between gap-2">
      <h2
        id={props.titleId}
        tabIndex={-1}
        className="m-0 type-subheading text-ink-heading outline-none"
      >
        {t('contents.title')}
      </h2>
      <button
        type="button"
        aria-label={t('contents.close')}
        onClick={props.close}
        // The kit's `.xb`: a 36 px quiet square with the control edge.
        className={buttonClassName({ variant: 'secondary', size: 'small' }, 'w-9 px-0')}
      >
        <CloseIcon />
      </button>
    </div>
  );
}

/**
 * The panel itself: the heading with ×, then the list.
 *
 * @returns the section
 */
function ContentsPanel(props: ChapterContentsPlaceProps & { close: () => void }) {
  const { t } = useTranslation('reading');
  const titleId = `${chapterContentsPanelId}-title`;
  // Opening moves focus to the heading, so the next Tab is inside the panel.
  useEffect(() => {
    document.getElementById(titleId)?.focus();
  }, [titleId]);
  const chapters = props.chapters === null ? null : readableChapters(props.chapters);
  // B22: a classic we only partly have lists its missing parts too, greyed out.
  const missing = useMissingParts(props.storySlug, props.isClassic);
  const listRef = useRef<HTMLOListElement>(null);
  useCurrentInView(listRef, chapters !== null);
  const reader = useContentsReader(props.storySlug, chapters);
  return (
    <section
      id={chapterContentsPanelId}
      aria-labelledby={titleId}
      // In the panel column it is its own box; in the sheet the sheet is the box, with its padding.
      className={cn('flex flex-col gap-4', props.isInSideColumn && 'box-surface rounded-card p-6')}
    >
      <ContentsHeading titleId={titleId} close={props.close} />
      {chapters === null && <p className="m-0 type-body text-ink-muted">{t('contents.loading')}</p>}
      {chapters !== null && missing.length > 0 && (
        <ReaderMissingContents
          listRef={listRef}
          chapters={chapters}
          missing={missing}
          storySlug={props.storySlug}
          currentCode={props.currentCode}
          reader={reader}
          listClassName={contentsListClass(props.isInSideColumn)}
        />
      )}
      {chapters !== null && missing.length === 0 && (
        <ol ref={listRef} className={contentsListClass(props.isInSideColumn)}>
          {chapters.map((chapter) => (
            <ContentsRow
              key={chapter.code}
              chapter={chapter}
              storySlug={props.storySlug}
              isCurrent={chapter.code === props.currentCode}
              reader={reader}
            />
          ))}
        </ol>
      )}
    </section>
  );
}

/**
 * Renders the open list in its place.
 *
 * @returns the panel, in the panel column or the sheet
 */
export function ChapterContentsPlace(props: ChapterContentsPlaceProps) {
  const { t } = useTranslation('reading');
  const close = useCloseAndReturn(props.onClose);
  useEscapeCloses(props.isInSideColumn, close);
  const panel = <ContentsPanel {...props} close={close} />;
  if (props.isInSideColumn) return panel;
  return (
    <ReaderSheet label={t('contents.title')} onClose={close}>
      {panel}
    </ReaderSheet>
  );
}
