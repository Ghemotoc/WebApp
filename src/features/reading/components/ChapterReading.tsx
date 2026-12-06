/**
 * ChapterReading: a chapter on screen for a reader who may read it (story S1-E4-01a; the
 * simplified design, bundle CALM-5, design handover Steps 2 to 4; boards New-Reader and
 * New-PhoneReader).
 *
 * From the top: the chapter bar (ChapterBar), then a row with the chapter on the left and, from
 * 1280 px, the side column "Reading tools" on the right (ReaderSideColumn through LazyReaderSideColumn, 360 px, 48 px apart).
 * The reader may hide the side column (WIDE-1, board B18-ReaderWide: the Side panel button): the
 * paper then sits in the middle, Contents and Characters open under the bar (tmc-reader-popover)
 * and the box advert follows the comments. Reading settings open at every width as a second bar
 * under the chapter bar (ReadingSettingsBar through ChapterBar's slot, board B04, NEWLOOK-5b).
 * The left side holds the paper (ReadingPaper), the chapter navigation (ChapterNavigation:
 * Previous, the dots and Next), after the latest chapter What next and the More by rows (StoryEnd,
 * BOOKS B06), About this story at the end of every chapter (ChapterEndAbout, WIDE-4), the 728 × 90
 * advert (position 1, never inside the text, S1-E4-01b), then the chapter's comments (S1-E6-01).
 * Below 1280 px the 300 × 250 advert (position 2) follows the comments, and the panels open in
 * the bottom sheet; the side column keeps its own short About this story (AboutThisStory).
 * Each advert is drawn once, in the one place it belongs at this width.
 * Contents (the chapter list, user story 2.2), Reading settings and a paragraph's comments are
 * closed by default and only one is open at a time (useReaderTools); Contents and Characters
 * open in the same place (ToolPanel). Time left: in the chapter bar by default; "On the page" in Reading settings
 * puts back the floating pill (ReadingTimeLeft) instead (handover Step 4, points 11 and 12).
 * Who uses it: ChapterReaderPage.
 * What it calls: useReadingProgress, useRecordRead → record_chapter_read(), useReadingMinutes,
 * useSavedPlace, useReadingLook, useReaderTools, useStoryPage → get_story_page() (the chapter
 * titles for the arrows and the facts in About this story), useIsWideReader. After a change of
 * language ("Read in", BOOKS B07) LanguageSwitchNote sits above the paper and brings back the
 * paragraph the reader was on.
 */
import { lazy, Suspense, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { LazyRailAd } from '@/features/ads/components/LazyRailAd';
import { useReadingMinutes } from '@/features/reading-habit/hooks/useReadingMinutes';
import { QuoteShareWatcher } from '@/features/sharing/components/QuoteShareWatcher';
import { SharedChapterContext } from '@/features/sharing/lib/sharedChapterContext';
import type { SpotRange } from '@/lib/chapter-blocks';
import type { AdPageContext } from '@/schemas/ads';
import { releaseForReader } from '@/lib/readerFirst';
import { useMinWidth } from '@/lib/useMinWidth';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { useAfterFirstPaint } from '../hooks/useAfterFirstPaint';
import { useIsWideReader } from '../hooks/useIsWideReader';
import { useReaderTools, type ReaderTools } from '../hooks/useReaderTools';
import { useReadingLook } from '../hooks/useReadingLook';
import { useReadingProgress } from '../hooks/useReadingProgress';
import { useReadingSettings } from '../hooks/useReadingSettings';
import { useRecordRead } from '../hooks/useRecordRead';
import { useSavedPlace } from '../hooks/useSavedPlace';
import { useStoryPage } from '../hooks/useStoryPage';
import { languageSwitchFrom } from '../lib/languageSwitchPlace';
import { ParagraphCommentsContext } from '../lib/paragraphCommentsContext';
import { minutesLeft } from '../lib/readingTimeLeft';
import { toSharedChapter } from '../lib/toSharedChapter';

import { ChapterBar } from './ChapterBar';
import { chapterCharactersPanelId } from './ChapterCharactersControl';
import { chapterContentsPanelId } from './ChapterContentsControl';
import { readingSettingsPanelId } from './ReadingSettingsControl';
import { ChapterComments } from './ChapterComments';
import { ChapterEndAboutWhenNear } from './ChapterEndAboutWhenNear';
import { ChapterNavigation } from './ChapterNavigation';
import { CommentSelectionWatcher } from './CommentSelectionWatcher';
import { CopyNotice } from './CopyNotice';
import { LazyReaderSideColumn } from './LazyReaderSideColumn';
import { AboveText, ChapterTextBlock, ReadingPaper } from './ReadingPaper';

/** Reading settings' bar, fetched when Aa is first pressed (the reader budget, S1-E4-01b). */
const ReadingSettingsBar = lazy(async () => {
  const module = await import('./ReadingSettingsBar');
  return { default: module.ReadingSettingsBar };
});

/** About this story in the side column, fetched with the column (the 1,320 KB budget, WIDE-4). */
const AboutThisStory = lazy(async () => {
  const module = await import('./AboutThisStory');
  return { default: module.AboutThisStory };
});

/** "You stay on chapter n.", fetched only after a change of language (BOOKS B07). */
const LanguageSwitchNote = lazy(() => import('./LanguageSwitchNote'));

/**
 * What follows the latest chapter (What next and the rows, BOOKS B06), fetched only after the
 * latest chapter, so Follow and the rows stay out of the first download (the same budget).
 */
const StoryEnd = lazy(async () => {
  const module = await import('./StoryEnd');
  return { default: module.StoryEnd };
});

/** Contents' place, fetched when Contents is first pressed (the same budget). */
const ChapterContentsPlace = lazy(async () => {
  const module = await import('./ChapterContentsPlace');
  return { default: module.ChapterContentsPlace };
});

/** Characters' place, fetched when Characters is first pressed (the same budget; LAYOUTS-3). */
const ChapterCharactersPlace = lazy(async () => {
  const module = await import('./ChapterCharactersPlace');
  return { default: module.ChapterCharactersPlace };
});

/**
 * The open bar panel, Characters or Contents, in its place (the side column from 1280 px,
 * the bottom sheet below), or nothing while neither is open. While a place's file loads, an empty
 * stand-in carries the panel's id, so the button's aria-controls never points at nothing (axe:
 * aria-valid-attr-value).
 *
 * @returns the panel, or null
 */
function ToolPanel(props: {
  chapter: ReaderChapter;
  story: StoryPageData | null;
  screen: ReturnType<typeof useChapterScreen>;
}) {
  const { chapter, story, screen } = props;
  const { tools, isWide } = screen;
  if (tools.isCharactersOpen) {
    return (
      <Suspense fallback={<div id={chapterCharactersPanelId} hidden />}>
        <ChapterCharactersPlace
          isInSideColumn={isWide}
          cast={chapter.playCast}
          language={chapter.story.languageCode}
          onClose={tools.closeCharacters}
        />
      </Suspense>
    );
  }
  if (tools.isContentsOpen) {
    return (
      <Suspense fallback={<div id={chapterContentsPanelId} hidden />}>
        <ChapterContentsPlace
          isInSideColumn={isWide}
          storySlug={chapter.story.slug}
          currentCode={chapter.code}
          chapters={story?.chapters ?? null}
          isClassic={story !== null && story.writer.classicAuthor !== null}
          onClose={tools.closeContents}
        />
      </Suspense>
    );
  }
  return null;
}

/**
 * Reading settings, the second bar under the chapter bar while Aa has it open (board B04,
 * NEWLOOK-5b), at every width. While its file loads, an empty stand-in carries its id, so Aa's
 * aria-controls never points at nothing (axe: aria-valid-attr-value).
 *
 * @returns the bar, or null while it is closed
 */
function SettingsBarWhenOpen(props: {
  chapter: ReaderChapter;
  screen: ReturnType<typeof useChapterScreen>;
}) {
  const { tools, look } = props.screen;
  if (!tools.isSettingsOpen) return null;
  return (
    <Suspense fallback={<div id={readingSettingsPanelId} hidden />}>
      <ReadingSettingsBar
        deviceSize={look.deviceSize}
        chapterCode={props.chapter.code}
        onClose={tools.closeSettings}
      />
    </Suspense>
  );
}

/** The floating pill, fetched only for a reader who puts time left on the page (the bar is the
 * default, handover Step 4, point 11), which keeps it out of the 1,320 KB first load. */
const ReadingTimeLeft = lazy(async () => {
  const module = await import('./ReadingTimeLeft');
  return { default: module.ReadingTimeLeft };
});

/**
 * A chapter's title in the story, by its code, for the navigation arrows' names.
 *
 * @param story - the story page, or null while it loads
 * @param code - the chapter's code, or null at either end
 * @returns the title, or null when not known
 */
function chapterTitle(story: StoryPageData | null, code: string | null): string | null {
  if (story === null || code === null) return null;
  return story.chapters.find((chapter) => chapter.code === code)?.title ?? null;
}

/**
 * What the chapter tells its adverts: the story and its language, never anything about the
 * reader (S1-E12-01).
 *
 * @param chapter - the chapter being read
 * @returns the adverts' context
 */
function adContextOf(chapter: ReaderChapter): AdPageContext {
  return { storySlug: chapter.story.slug, language: chapter.story.languageCode };
}

/**
 * The 300 × 250 advert: at the foot of the side column from 1280 px, after About this story
 * below that (handover Step 3, point 7).
 *
 * @returns the advert
 */
function SideAdvert({ chapter }: { chapter: ReaderChapter }) {
  return (
    <PageAdSlot
      pageKey="chapter"
      position={2}
      context={adContextOf(chapter)}
      isSpaceReserved={false}
    />
  );
}

/**
 * The box advert under the comments when there is no side column (below 1280 px, or hidden).
 * About this story is at the end of the chapter instead (ChapterEndAbout, WIDE-4).
 *
 * @returns the advert in its own centred column
 */
function AdvertBelowComments({ chapter }: { chapter: ReaderChapter }) {
  return (
    <div className="mx-auto mt-8 flex w-full max-w-[760px] flex-col gap-6">
      <SideAdvert chapter={chapter} />
    </div>
  );
}

/**
 * What follows the paper: the chapter navigation, the copy notice, the "Share quote" watcher, the
 * selection's Comment watcher (READER-SELECT), What
 * next after the latest chapter (BOOKS B06), the 728 × 90 advert (S1-E12-01) and the comments (S1-E6-01).
 *
 * The copy notice and the "Share quote" watcher listen for a copy or a selection from the first
 * paint, so a reader who selects at once is never missed. The navigation, the advert and the
 * comments wait for `hasPainted` (useAfterFirstPaint), so the text paints first on a slow phone.
 *
 * @returns the parts in reading order
 */
function UnderThePaper(props: {
  chapter: ReaderChapter;
  story: StoryPageData | null;
  hasPainted: boolean;
}) {
  const { chapter, story, hasPainted } = props;
  const sharedChapter = useMemo(() => toSharedChapter(chapter), [chapter]);
  return (
    <>
      {hasPainted && (
        <ChapterNavigation
          chapter={chapter}
          previousTitle={chapterTitle(story, chapter.previousCode)}
          nextTitle={chapterTitle(story, chapter.nextCode)}
        />
      )}
      {/* The copy notice is for writers' stories only; a classic copies freely (CLASSIC-COPY). */}
      {!chapter.story.isClassic && <CopyNotice penName={chapter.story.writer.displayName} />}
      <QuoteShareWatcher chapter={sharedChapter} />
      <CommentSelectionWatcher />
      {hasPainted && <TheRestUnderThePaper chapter={chapter} story={story} />}
    </>
  );
}

/**
 * After the latest chapter, What next and the rows (board B06-ReaderLast), then About this story
 * (WIDE-4, board B18: after the navigation, before the advert and the comments, fetched when
 * near), the 728 × 90 advert and the comments, drawn once the text has painted.
 *
 * @returns what follows the latest chapter, About this story, the advert and the comments
 */
function TheRestUnderThePaper(props: { chapter: ReaderChapter; story: StoryPageData | null }) {
  const { chapter, story } = props;
  return (
    <>
      {chapter.nextCode === null && (
        <div className="mx-auto w-full max-w-[760px]">
          <Suspense fallback={null}>
            <StoryEnd chapter={chapter} />
          </Suspense>
        </div>
      )}
      <ChapterEndAboutWhenNear story={story} chapterTotal={chapter.total} />
      <PageAdSlot
        pageKey="chapter"
        position={1}
        context={adContextOf(chapter)}
        className="mx-auto mt-8 flex w-full max-w-[760px] justify-center"
      />
      <div className="mx-auto w-full max-w-[760px]">
        <ChapterComments address={{ storySlug: chapter.story.slug, chapterCode: chapter.code }} />
      </div>
    </>
  );
}

/**
 * The page the advert rails are for, or null where they don't show: below 1000 px, so a phone
 * asks for nothing, and beside the side column (WIDE-2).
 *
 * @param chapter - the open chapter
 * @param hasSideColumn - true while the side column is drawn
 * @returns the rails' page, or null
 */
function useRailContext(chapter: ReaderChapter, hasSideColumn: boolean): AdPageContext | null {
  const hasRoomForRails = useMinWidth(1000);
  if (!hasRoomForRails || hasSideColumn) return null;
  return adContextOf(chapter);
}

/**
 * The row of the chapter and, from 1280 px, the side column; without the side column, the two
 * thin advert rails at its edges once AdSense is live (WIDE-2, board B18: two from about
 * 1200 px, the right one only from about 1000 px, none below; styles/index.css lays the row out
 * as a grid only while a rail is drawn). The chapter's own column is the same element at every
 * width, so crossing 1280 px never redraws the text (the reader's selection and place stay).
 *
 * @param props.side - the side column, or null
 * @param props.railContext - the page for the rails' advert, or null for no rails
 * @returns the row
 */
function ReaderRow(props: {
  side: ReactNode;
  railContext: AdPageContext | null;
  children: ReactNode;
}) {
  const { side } = props;
  // The rails show only where there is no side column.
  const railContext = side === null ? props.railContext : null;
  const rowClass = side === null ? 'tmc-reader-row tmc-reader-row--single' : 'tmc-reader-row';
  return (
    <div className={`${rowClass} mt-6`}>
      {railContext !== null && <LazyRailAd context={railContext} side="left" />}
      <div className="flex min-w-0 flex-col">{props.children}</div>
      {side}
      {railContext !== null && <LazyRailAd context={railContext} side="right" />}
    </div>
  );
}

/**
 * The note after a change of language, above the paper, as wide as the paper (BOOKS B07, user
 * story 2.7): only when "Read in" opened this page and the chapter's text is on screen.
 *
 * @returns the note, or nothing
 */
function AfterLanguageSwitch(props: { chapter: ReaderChapter; look: ReadingLook }) {
  const { chapter, look } = props;
  const change = languageSwitchFrom(useLocation().state);
  if (change === null || chapter.body === null) return null;
  const style = { maxWidth: `calc(${look.columnWidth}px + 2 * var(--reading-page-pad))` };
  return (
    <Suspense fallback={null}>
      <LanguageSwitchNote
        chapter={{ kind: chapter.kind, kindNumber: chapter.kindNumber }}
        block={change.block}
        style={style}
      />
    </Suspense>
  );
}

/**
 * Reads the chapter's progress and keeps the reader's place, minutes and read count.
 *
 * @returns the text's element, the progress and the saved places
 */
function useReadingTrack(chapter: ReaderChapter, hasText: boolean) {
  const textRef = useRef<HTMLDivElement>(null);
  const progress = useReadingProgress(textRef, hasText);
  useRecordRead(chapter.story.slug, chapter.code, hasText);
  // IDEAS-1b: a minute for each minute of active reading, only for a reader who keeps a streak.
  useReadingMinutes();
  // S1-E4-03: keep the reader's place and offer the one saved last time.
  const places = useSavedPlace(chapter.story.slug, chapter.code, progress, hasText);
  return { textRef, progress, ...places };
}

/** The look useReadingLook works out. */
type ReadingLook = ReturnType<typeof useReadingLook>;

/** The progress and places useReadingTrack keeps. */
type ReadingTrack = ReturnType<typeof useReadingTrack>;

/**
 * The paper with the chapter's text on it, and what sits above the text.
 *
 * @returns the paper
 */
function PaperWithText(props: {
  chapter: ReaderChapter;
  spot: SpotRange | null;
  look: ReadingLook;
  track: ReadingTrack;
}) {
  const { chapter, spot, look, track } = props;
  const sharedChapter = useMemo(() => toSharedChapter(chapter), [chapter]);
  return (
    <ReadingPaper look={look} chapter={chapter}>
      {chapter.body !== null && (
        <SharedChapterContext.Provider value={sharedChapter}>
          <ChapterTextBlock
            chapter={chapter}
            body={chapter.body}
            textRef={track.textRef}
            look={look}
            spot={spot}
          >
            <AboveText
              chapter={chapter}
              spot={spot}
              savedPercent={track.savedPercent}
              placePercent={track.placePercent}
              textRef={track.textRef}
            />
          </ChapterTextBlock>
        </SharedChapterContext.Provider>
      )}
    </ReadingPaper>
  );
}

/**
 * Everything the chapter screen works out: the reading track, the look, the width, the panels'
 * state, the story's facts, the minutes for the bar and whether the parts under the paper show yet.
 *
 * @returns the screen's state
 */
function useChapterScreen(chapter: ReaderChapter) {
  // Since S1-E4-04 every answer has text (visitors get TeaserPage); the check stays for safety.
  const hasText = chapter.body !== null;
  const track = useReadingTrack(chapter, hasText);
  // S1-E4-02: the reader's own font, size, spacing, width, theme and where time left shows.
  const look = useReadingLook(chapter.code);
  const isWide = useIsWideReader();
  // WIDE-1 (board B18): the side column shows from 1280 px unless the reader hid it.
  const hasSideColumn = isWide && look.sidePanel;
  const [threadSlot, setThreadSlot] = useState<HTMLElement | null>(null);
  // A paragraph's comments open in the side column only while there is one; otherwise under it.
  const tools = useReaderTools(chapter, hasText, hasSideColumn ? threadSlot : null);
  const { story } = useStoryPage(chapter.story.slug);
  // Handover Step 4, point 11: the minutes left sit in the bar unless the reader chose the page.
  const isTimeInBar = hasText && look.timeLeft === 'bar';
  const barMinutes = isTimeInBar ? minutesLeft(chapter.minutesToRead, track.progress) : null;
  // Most parts under the paper wait one frame, so the first paragraph paints sooner on a slow
  // phone (useAfterFirstPaint; the S1-E4-01b budget).
  const hasPainted = useAfterFirstPaint();
  // The first paragraph is painted: the app's other requests may go now (src/lib/readerFirst.ts).
  useEffect(() => {
    if (hasPainted) releaseForReader();
  }, [hasPainted]);
  // Without the side column (below 1280 px, or hidden), its box advert follows
  // the comments, once the text has painted.
  const hasFactsBelow = hasText && hasPainted && !hasSideColumn;
  return {
    hasText,
    track,
    look,
    isWide,
    hasSideColumn,
    setThreadSlot,
    tools,
    story,
    barMinutes,
    hasPainted,
    hasFactsBelow,
  };
}

/**
 * What the chapter bar's buttons show and do: Aa, Contents and, for a play, Characters.
 *
 * @param chapter - the chapter being read
 * @param tools - the reader's panels (useReaderTools)
 * @param isWide - true from 1280 px, where the Side panel button shows
 * @returns each button's state, or null to leave it out
 */
function useBarControls(chapter: ReaderChapter, tools: ReaderTools, isWide: boolean) {
  // Aa for everyone: a reader's settings go to the account, a visitor's stay in this browser
  // (BOOKS B04, user story 2.4).
  const aa = { isOpen: tools.isSettingsOpen, onToggle: tools.toggleSettings };
  // Contents only when there is more than one chapter to list (user story 2.2).
  const contents =
    chapter.total > 1 ? { isOpen: tools.isContentsOpen, onToggle: tools.toggleContents } : null;
  // Characters only for a play with a cast (LAYOUTS-3; board B16).
  const characters =
    chapter.layout === 'play' && chapter.playCast.length > 0
      ? { isOpen: tools.isCharactersOpen, onToggle: tools.toggleCharacters }
      : null;
  // WIDE-1: Side panel beside Aa only from 1280 px, where there is a side column to hide.
  const sidePanel = useSidePanelToggle(isWide);
  return { aa, contents, characters, sidePanel };
}

/**
 * The Side panel button's state and toggle (WIDE-1, board B18), saved like every reading setting.
 *
 * @param isWide - true from 1280 px
 * @returns the button's state, or null below 1280 px
 */
function useSidePanelToggle(isWide: boolean) {
  const { settings, change } = useReadingSettings();
  if (!isWide) return null;
  return {
    isShown: settings.sidePanel,
    onToggle: () => change({ sidePanel: !settings.sidePanel }),
  };
}

/**
 * Renders the chapter; `spot` is the shared passage, if any (S1-E4-11).
 *
 * @returns the bar, the row with the paper and its side column, and the floating parts
 */
export function ChapterReading(props: { chapter: ReaderChapter; spot: SpotRange | null }) {
  const { chapter } = props;
  const { t } = useTranslation('reading');
  const screen = useChapterScreen(chapter);
  const { hasText, look, isWide, hasSideColumn, tools, story, hasPainted } = screen;
  const settingsPanel = <ToolPanel chapter={chapter} story={story} screen={screen} />;
  const side = hasSideColumn ? (
    <LazyReaderSideColumn
      onThreadSlot={screen.setThreadSlot}
      settings={settingsPanel}
      about={
        <Suspense fallback={null}>
          <AboutThisStory
            story={story}
            chapterTotal={chapter.total}
            nextChapter={chapter.nextChapter}
          />
        </Suspense>
      }
    >
      <SideAdvert chapter={chapter} />
    </LazyReaderSideColumn>
  ) : null;
  const { aa, contents, characters, sidePanel } = useBarControls(chapter, tools, isWide);
  const railContext = useRailContext(chapter, hasSideColumn);
  return (
    <>
      <title>
        {t('reader.documentTitle', { chapter: chapter.title, story: chapter.story.title })}
      </title>
      <ChapterBar
        chapter={chapter}
        minutesLeft={screen.barMinutes}
        progress={screen.track.progress}
        settings={aa}
        contents={contents}
        characters={characters}
        sidePanel={sidePanel}
        settingsBar={<SettingsBarWhenOpen chapter={chapter} screen={screen} />}
      />
      {/* WIDE-1: with the side column hidden, the panels open as a small panel under the bar. */}
      {isWide && !hasSideColumn && <div className="tmc-reader-popover">{settingsPanel}</div>}
      <ParagraphCommentsContext.Provider value={tools.paragraphComments}>
        <ReaderRow side={side} railContext={railContext}>
          <AfterLanguageSwitch chapter={chapter} look={look} />
          <PaperWithText chapter={chapter} spot={props.spot} look={look} track={screen.track} />
          {hasText && <UnderThePaper chapter={chapter} story={story} hasPainted={hasPainted} />}
          {screen.hasFactsBelow && <AdvertBelowComments chapter={chapter} />}
        </ReaderRow>
      </ParagraphCommentsContext.Provider>
      {!isWide && settingsPanel}
      {hasText && look.timeLeft === 'page' && (
        <Suspense fallback={null}>
          <ReadingTimeLeft minutesToRead={chapter.minutesToRead} progress={screen.track.progress} />
        </Suspense>
      )}
    </>
  );
}
