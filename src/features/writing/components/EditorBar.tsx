/**
 * EditorBar: the chapter editor's own bar (board D05, user story 5.5; NEWLOOK-7b).
 *
 * From 1024 px it is the only bar on the page, as every editor board draws it (D05, D06, D13 to
 * D15, D20): 64 px on the lilac ground with its line under it, 32 px in from each side. At the
 * left a quiet button with a chevron and the story's title leads back to the story's chapters,
 * then the meta line "Chapter 4 · Draft · Saved". At the right: the chapter's layout as a small
 * segmented track (Prose, Poem, Play; LayoutChoice moved here from the paper), Focus mode (kept
 * from the editor's notes, docs/board-fixes.md), Compare versions (only after the chapter changed
 * on another device, S1-E3-02b), the quiet Preview and Schedule buttons, and Publish chapter, the
 * page's one raspberry button. Schedule opens the publish dialog on Later (board D06).
 * Below 1024 px it is header A and the only bar on the screen (no tab bar): Back, "Chapter 16"
 * with "Saved · 240 words", and Publish.
 * In History (board D20) the bar keeps the way back to the story and reads "Chapter 4 · comparing
 * with Yesterday, 21:40", with only the quiet "Back to writing" at the right.
 * Who uses it: ChapterEditorPage. What it calls: SaveWord, CompactSegments and
 * usePageOwnsEveryHeader (so the website's top bar steps aside); the buttons call back to the page.
 */
import { Link } from 'react-router';

import { usePageOwnsEveryHeader } from '@/app/shell/pageHeaderContext';
import { ChevronLeftIcon } from '@/components/icons/ChevronLeftIcon';
import { CompactSegments } from '@/components/ui/CompactSegments';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { BackArrowIcon } from '@/features/reading/components/ReaderIcons';
import { languageAttributes } from '@/lib/text-direction';

import type { ChapterLayout, ChapterStatus } from '../api/chapters';
import type { SaveState } from '../hooks/useAutosave';
import type { ChapterLayoutState } from '../hooks/useChapterLayout';
import { useEditorTranslation } from '../registerEditorTranslations';

import { SaveWord } from './SaveWord';

/** What the bar needs. */
export interface EditorBarProps {
  storySlug: string;
  storyTitle: string;
  /** The story's language, so a screen reader says its title right (WCAG 3.1.2). */
  storyLanguage: string;
  /** "Chapter 3", or "Prologue" for a prologue (CHAPTER-KINDS). */
  chapterHeading: string;
  /** Draft, Scheduled or Published: the meta line's second word (board D05). */
  chapterStatus: ChapterStatus;
  wordCount: number;
  saveState: SaveState;
  /** The chapter's layout and its change (useChapterLayout). */
  layout: ChapterLayoutState;
  isFocusMode: boolean;
  onFocusModeChange: (isOn: boolean) => void;
  /** True after a conflict: Compare versions shows. */
  canCompare: boolean;
  onCompare: () => void;
  onPreview: () => void;
  /** Opens the publish dialog on Later (board D06). */
  onSchedule: () => void;
  onPublish: () => void;
  /** In History (board D20): the moment compared with Now (null with Now picked) and the way
   *  back; null while writing. */
  history: { comparingWith: string | null; onBack: () => void } | null;
}

/** The written layouts in the board's order: Prose, Poem, Play. */
const barLayoutOrder: ChapterLayout[] = ['prose', 'poem', 'play'];

/**
 * The bar's layouts: the board's three, then any other the chapter is offered (Recipe on
 * Non-fiction while the flag is on, COOK-2a), in the order offered.
 *
 * @param offered - the layouts the chapter may switch to (useChapterLayout)
 * @returns the layouts in the bar's order
 */
function barLayouts(offered: readonly ChapterLayout[]): ChapterLayout[] {
  const written = barLayoutOrder.filter((value) => offered.includes(value));
  const others = offered.filter((value) => !barLayoutOrder.includes(value));
  return [...written, ...others];
}

/** The round 44 px quiet icon button's classes, for header A. */
const iconButton =
  'inline-flex size-11 shrink-0 items-center justify-center rounded-full text-ink-heading no-underline hover:bg-tint';

/**
 * The meta line's parts after "Chapter 16": the save words and the word count, joined by dots
 * (header A only; from 1024 px the count sits at the foot of the paper).
 *
 * @returns the line, as elements, so the save words keep their colour
 */
function SaveAndWords({ saveState, wordCount }: { saveState: SaveState; wordCount: number }) {
  const { t } = useEditorTranslation();
  const hasSaveWord = saveState.kind !== 'idle';
  return (
    <>
      {hasSaveWord && <SaveWord state={saveState} />}
      {hasSaveWord && ' · '}
      {t('wordCount', { count: wordCount })}
    </>
  );
}

/**
 * The quiet button back to the story's chapters, named by the story's title (board D05: "‹ Under
 * the Lift"). Its name starts with "Back to chapters" for screen readers and keeps the visible
 * title in it (WCAG 2.5.3, label in name).
 */
function BackToStory(props: { storySlug: string; storyTitle: string; storyLanguage: string }) {
  const { t } = useEditorTranslation();
  return (
    <Link
      to={`/write/s/${props.storySlug}/chapters`}
      className={buttonClassName({ variant: 'secondary' }, 'max-w-60 min-w-0 shrink-0 xl:max-w-80')}
    >
      <ChevronLeftIcon size={16} className="shrink-0" />
      <span className="sr-only">{t('bar.back')}: </span>
      <span {...languageAttributes(props.storyLanguage)} className="truncate">
        {props.storyTitle}
      </span>
    </Link>
  );
}

/** In History: "Chapter 4 · comparing with Yesterday, 21:40" (board D20). */
function HistoryMetaLine(props: EditorBarProps) {
  const { t } = useEditorTranslation();
  const comparingWith = props.history?.comparingWith ?? null;
  return (
    <p className="m-0 max-w-none min-w-0 truncate type-meta text-ink-muted">
      {comparingWith === null
        ? t('history.barMetaNow', { heading: props.chapterHeading })
        : t('history.barMeta', { heading: props.chapterHeading, moment: comparingWith })}
    </p>
  );
}

/** "Chapter 4 · Draft · Saved": the chapter, its state and the save (board D05). */
function ChapterMetaLine(props: EditorBarProps) {
  const { t } = useEditorTranslation();
  if (props.history !== null) return <HistoryMetaLine {...props} />;
  const hasSaveWord = props.saveState.kind !== 'idle';
  return (
    <p className="m-0 max-w-none min-w-0 truncate type-meta text-ink-muted">
      {props.chapterHeading}
      {' · '}
      {t(`bar.status.${props.chapterStatus}`)}
      {hasSaveWord && ' · '}
      <SaveWord state={props.saveState} />
    </p>
  );
}

/** Prose, Poem and Play as the bar's small segmented track (board D05; LAYOUTS-1). */
function BarLayoutChoice({ layout }: { layout: ChapterLayoutState }) {
  const { t } = useEditorTranslation();
  return (
    <div className="shrink-0" aria-busy={layout.isSaving}>
      <CompactSegments<ChapterLayout>
        legend={t('layout.label')}
        name="chapter-layout"
        options={barLayouts(layout.offered).map((value) => ({
          value,
          label: t(`layout.options.${value}`),
        }))}
        value={layout.layout}
        onChange={layout.change}
      />
      {/* What the picked layout does, said once it changes (the track shows no hint). */}
      <span className="sr-only" aria-live="polite">
        {t(`layout.hints.${layout.layout}`)}
      </span>
    </div>
  );
}

/** In History the bar's one button: the quiet "Back to writing" (board D20). */
function BackToWriting({ onBack, className }: { onBack: () => void; className?: string }) {
  const { t } = useEditorTranslation();
  return (
    <button
      type="button"
      onClick={onBack}
      className={buttonClassName({ variant: 'secondary' }, className)}
    >
      {t('history.backToWriting')}
    </button>
  );
}

/** The buttons at the right end: Focus mode, Compare, Preview, Schedule and Publish chapter. */
function BarActions(props: EditorBarProps) {
  const { t } = useEditorTranslation();
  if (props.history !== null) return <BackToWriting onBack={props.history.onBack} />;
  return (
    <div className="flex shrink-0 items-center gap-4">
      <button
        type="button"
        aria-pressed={props.isFocusMode}
        onClick={() => props.onFocusModeChange(!props.isFocusMode)}
        // From 1280 px only: at 1024 the board's five controls fill the bar (docs/board-fixes.md).
        className={buttonClassName({ variant: 'text' }, 'hidden xl:inline-flex')}
      >
        {t('bar.focusMode')}
      </button>
      {props.canCompare && (
        <button
          type="button"
          onClick={props.onCompare}
          className={buttonClassName({ variant: 'text' })}
        >
          {t('conflict.compare')}
        </button>
      )}
      <button
        type="button"
        onClick={props.onPreview}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t('bar.preview')}
      </button>
      <button
        type="button"
        onClick={props.onSchedule}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t('bar.schedule')}
      </button>
      <button type="button" onClick={props.onPublish} className={buttonClassName()}>
        {t('bar.publishChapter')}
      </button>
    </div>
  );
}

/** The bar from 1024 px: 64 px on the lilac ground, sticky at the top (kit .edbar). */
function WideBar(props: EditorBarProps) {
  const { t } = useEditorTranslation();
  return (
    <nav
      aria-label={t('bar.label')}
      className="sticky top-0 z-20 hidden h-16 items-center gap-4 border-b border-hero-line bg-hero px-8 lg:flex"
    >
      <BackToStory
        storySlug={props.storySlug}
        storyTitle={props.storyTitle}
        storyLanguage={props.storyLanguage}
      />
      <ChapterMetaLine {...props} />
      <span className="flex-1" />
      {props.history === null && <BarLayoutChoice layout={props.layout} />}
      <BarActions {...props} />
    </nav>
  );
}

/** Header A, below 1024 px: Back, the chapter with its save and words, and Publish. */
function NarrowBar(props: EditorBarProps) {
  const { t } = useEditorTranslation();
  return (
    <nav
      aria-label={t('bar.label')}
      className="tmc-chapter-bar glass-float sticky z-20 flex items-center gap-2 rounded-full p-2 lg:hidden"
    >
      <Link
        to={`/write/s/${props.storySlug}/chapters`}
        aria-label={t('bar.back')}
        className={iconButton}
      >
        <BackArrowIcon />
      </Link>
      <p className="m-0 max-w-none min-w-0 flex-1 text-center type-body leading-5 font-semibold text-ink-heading">
        <span className="block truncate">{props.chapterHeading}</span>
        <span className="block truncate type-meta font-normal text-ink-muted">
          <SaveAndWords saveState={props.saveState} wordCount={props.wordCount} />
        </span>
      </p>
      {props.history === null ? (
        <button
          type="button"
          onClick={props.onPublish}
          className={buttonClassName({}, 'h-10 shrink-0')}
        >
          {t('bar.publish')}
        </button>
      ) : (
        <BackToWriting onBack={props.history.onBack} className="h-10 shrink-0" />
      )}
    </nav>
  );
}

/**
 * Renders the bar: the wide one from 1024 px, header A below.
 *
 * @returns both bars; CSS shows the one for the screen's width
 */
export function EditorBar(props: EditorBarProps) {
  // The editor's bar stands in for the website's top bar at every width (board D05).
  usePageOwnsEveryHeader();
  return (
    <>
      <WideBar {...props} />
      <NarrowBar {...props} />
    </>
  );
}
