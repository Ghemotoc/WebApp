/**
 * StoryChapterRow: one row of the story page's chapter list, and the fold row that stands in for a
 * run of chapters (story S1-E3-03; redrawn to board B01 in NEWLOOK-5a, kit `.chl`).
 *
 * A row is the chapter's number in the meta type, its title (a link to the reader once it is
 * published), and on the right what the reader needs to know: a tick for a chapter read, how far
 * in for the chapter they stopped in, "New" for one out this week, "Draft" or "Scheduled" in the
 * owner's preview and "<language> only for now" for a chapter not translated yet. The chapter to
 * read next sits on the hero fill (`.cur`). A fold row says "Chapters 3 to 12", "Read" under it
 * when the reader is past them, and a small "Show 10" button.
 * Who uses it: StoryChapterList. What it calls: chapter-kinds for the names, languageOwnName.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { StoryPlace } from '@/features/library/api/library';
import { chapterHeading, chapterPhrase } from '@/lib/chapter-kinds';
import { languageOwnName } from '@/lib/language-names';

import type { StoryPageChapter } from '../api/storyPage';
import { isNewChapter } from '../lib/storyPageNumbers';
import { useEditionsTranslation } from '../registerEditionsTranslations';

/** Where a row stands for the reader. */
export type ChapterRowState = 'unread' | 'read' | 'place';

/** Board B01's row: 12 px above and below, the line under it, 16 px between the parts. */
const rowClass = 'flex items-center gap-4 border-b border-border py-3 text-ink';

/** The chapter to read next (kit `.chl li.cur`): the hero fill, 12 px round, semibold. */
const currentRowClass =
  'mt-2 -mx-3 flex items-center gap-4 rounded-field bg-hero p-3 font-semibold text-ink';

/** The number column: 24 px, in the meta type (kit `.chl li .n`). */
const numberClass = 'w-6 flex-none type-meta';

/** The right-hand part: meta type, never wrapping (kit `.chl li .r`). */
const rightClass = 'inline-flex items-center gap-2 type-meta whitespace-nowrap text-ink-muted';

/**
 * The title as the list shows it: a chapter's own title (its number has a column of its own), or
 * the kind's name for a prologue, an epilogue or another named kind ("Prologue: The fire").
 *
 * @param chapter - the chapter
 * @param t - the reading namespace's translate function
 * @returns the words of the title
 */
function chapterListTitle(chapter: StoryPageChapter, t: TFunction<'reading'>): string {
  // Step 1: a numbered chapter shows its title alone; an empty one says "Untitled".
  if (chapter.kind === 'chapter' && chapter.kindNumber !== null) {
    return chapter.title === '' ? t('storyPage.untitledChapter') : chapter.title;
  }
  // Step 2: the other kinds are named; a title that only repeats the name isn't said twice.
  const kindName = chapterHeading(t, chapter);
  const title = chapter.title.trim();
  if (title === '' || title.toLocaleLowerCase() === kindName.toLocaleLowerCase()) return kindName;
  return t('storyPage.namedChapter', { kind: kindName, title });
}

/**
 * The title: a link to the reader for a published chapter (to the reader's own place, "#resume",
 * in the chapter they stopped in), plain text for a draft or scheduled one.
 *
 * @returns the title
 */
function ChapterTitle(props: {
  chapter: StoryPageChapter;
  storySlug: string;
  place: StoryPlace | null;
}) {
  const { t } = useTranslation('reading');
  const { chapter, storySlug, place } = props;
  const title = chapterListTitle(chapter, t);
  if (chapter.status !== 'published') {
    return (
      <span data-chapter-title className="break-words">
        {title}
      </span>
    );
  }
  const isPlace = place !== null && place.chapterCode === chapter.code;
  // The name says where the link goes back to, starting with the visible title (WCAG 2.5.3).
  const placeName = isPlace
    ? `${title}. ${chapterPhrase(
        t,
        chapter,
        { numbered: 'storyPage.youAreHereLink', named: 'storyPage.youAreHereLinkNamed' },
        { percent: place.percent },
      )}`
    : undefined;
  return (
    <Link
      data-chapter-title
      to={`/s/${storySlug}/${chapter.code}${isPlace ? '#resume' : ''}`}
      aria-label={placeName}
      className="break-words text-inherit no-underline hover:underline"
    >
      {title}
    </Link>
  );
}

/**
 * The right-hand part of a row, in the order a reader looks for it.
 *
 * @returns the tick, the percentage, "New" or the state in words
 */
function ChapterRowEnd(props: {
  chapter: StoryPageChapter;
  state: ChapterRowState;
  percent: number | null;
  originalLanguage: string | null;
}) {
  const { t } = useTranslation('reading');
  const { t: editionsText } = useEditionsTranslation();
  const { chapter, state, percent, originalLanguage } = props;
  // Step 1: the owner's preview says a chapter isn't out yet, in words (handover Step 3).
  if (chapter.status === 'draft')
    return <span className={rightClass}>{t('storyPage.draftChapter')}</span>;
  if (chapter.status === 'scheduled') {
    return <span className={rightClass}>{t('storyPage.scheduledChapter')}</span>;
  }
  // Step 2: a chapter not translated yet opens the "not translated yet" notice (TRANSLATE-1b).
  const onlyIn =
    !chapter.isTranslated && originalLanguage !== null
      ? editionsText('onlyForNow', { language: languageOwnName(originalLanguage) })
      : null;
  return (
    <span className={rightClass}>
      {onlyIn}
      {state === 'read' && (
        <>
          <CheckIcon size={16} aria-hidden="true" />
          <span className="sr-only">{t('storyPage.chapterRead')}</span>
        </>
      )}
      {state === 'place' && percent !== null && t('storyPage.placePercent', { percent })}
      {/* "New": white words on the raspberry fill, 24 px (kit `.new`). */}
      {isNewChapter(chapter, new Date()) && (
        <span className="inline-flex h-6 items-center rounded-field bg-link px-2 type-kicker font-semibold text-on-primary">
          {t('storyPage.newChapter')}
        </span>
      )}
    </span>
  );
}

/** What one chapter row needs. */
export interface StoryChapterRowProps {
  chapter: StoryPageChapter;
  storySlug: string;
  place: StoryPlace | null;
  state: ChapterRowState;
  /** True for the chapter to read next, drawn on the hero fill. */
  isCurrent: boolean;
  originalLanguage: string | null;
  /** True while the row sits inside a closed fold. */
  isFolded: boolean;
}

/**
 * Renders one chapter row.
 *
 * @returns the list item
 */
export function StoryChapterRow(props: StoryChapterRowProps) {
  const { chapter, storySlug, place, state, isCurrent, originalLanguage, isFolded } = props;
  return (
    <li hidden={isFolded} className={isCurrent ? currentRowClass : rowClass}>
      <span className={numberClass}>{chapter.kindNumber ?? ''}</span>
      <span className="min-w-0 flex-1">
        <ChapterTitle chapter={chapter} storySlug={storySlug} place={place} />
      </span>
      <ChapterRowEnd
        chapter={chapter}
        state={state}
        percent={state === 'place' ? (place?.percent ?? null) : null}
        originalLanguage={originalLanguage}
      />
    </li>
  );
}

/** What a fold row needs. */
export interface ChapterFoldRowProps {
  /** The first and last chapter numbers it stands in for. */
  from: number;
  to: number;
  count: number;
  /** True when the reader is past every chapter in it. */
  isRead: boolean;
  onOpen: () => void;
}

/**
 * The fold row (kit `.chl li.chfold`): "Chapters 3 to 12", "Read" under it when it applies, and
 * "Show 10", a 32 px quiet button that opens the whole list.
 *
 * @returns the list item
 */
export function ChapterFoldRow({ from, to, count, isRead, onOpen }: ChapterFoldRowProps) {
  const { t } = useTranslation('reading');
  return (
    <li className={`${rowClass} text-ink-muted`}>
      <span className={numberClass} />
      <span className="min-w-0 flex-1">
        {t('storyPage.foldRange', { from, to })}
        {isRead && <small className="block type-meta">{t('storyPage.foldRead')}</small>}
      </span>
      <button
        type="button"
        aria-expanded={false}
        aria-controls="story-chapter-rows"
        aria-label={t('storyPage.showChapterRange', { from, to })}
        onClick={onOpen}
        className={buttonClassName({ variant: 'secondary', size: 'sm' })}
      >
        {t('storyPage.showCount', { value: count })}
      </button>
    </li>
  );
}
