/**
 * ChapterReading: a chapter on screen for a reader who may read it (story S1-E4-01a; the
 * simplified design, bundle CALM-5, design handover Steps 2 to 4; boards New-Reader and
 * New-PhoneReader).
 *
 * From the top: the chapter bar (ChapterBar), then the row the boards draw (B02, B03 and B18,
 * NEWLOOK-5b; the kit's `.rgrid`): from 1280 px the text column (at most 720 px) between two
 * 160 × 600 advert rails, from 1024 px the text with the right rail only, and below that the text
 * alone. A panel (Contents, Characters or the notes on a paragraph) opens in a 360 px column in
 * the right rail's place from 1024 px (ReaderSideColumn through LazyReaderSideColumn), and in the
 * bottom sheet below that. A reader who sets "Side panel when a chapter opens" to Hidden in
 * Settings › Reading (board J34; WIDE-1) keeps the text's whole width: Contents and Characters
 * then open as a small panel under the bar (tmc-reader-popover) and a paragraph's notes in the
 * bottom sheet. Reading settings open at every width as a second bar under the chapter bar
 * (ReadingSettingsBar through ChapterBar's slot, board B04). The row's CSS is
 * `.tmc-reader-row` in styles/index.css.
 * The text column holds the paper (ReadingPaper), at the end of a story the "What next" box
 * (WhatNext, board B06), the 728 × 90 advert (position 1, never inside the text, S1-E4-01b;
 * boards B02, B05 and B06 put it right after the chapter's end), the chapter navigation
 * (ChapterNavigation: the previous chapter, the dots and the next), About this story at the end
 * of every chapter (ChapterEndAbout, WIDE-4), after the latest chapter the More by rows
 * (StorySuggestionsWhenNear, S1-E15-06), then the chapter's comments (S1-E6-01).
 * The boards draw no 300 × 250 box advert in the reader, so it has none (NEWLOOK-5b).
 * Contents (the chapter list, user story 2.2), Reading settings and a paragraph's comments are
 * closed by default and only one is open at a time (useReaderTools); Contents and Characters
 * open in the same place (ToolPanel). Time left: in the chapter bar by default; "On the page" in Reading settings
 * puts back the floating pill (ReadingTimeLeft) instead (handover Step 4, points 11 and 12).
 * Who uses it: ChapterReaderPage.
 * What it calls: useReadingProgress, useRecordRead → record_chapter_read(), useReadingMinutes,
 * useSavedPlace, useReadingLook, useReaderTools, useStoryPage → get_story_page() (the chapter
 * titles for the navigation, the facts in About this story and the chapter's words in the bar,
 * chapterWordCount, V85), useIsWideReader. After a change of
 * language ("Read in", BOOKS B07) LanguageSwitchNote brings back the paragraph the reader was on
 * and tells a screen reader so.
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
import { chapterUnitOf } from '@/lib/chapter-kinds';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { useAfterFirstPaint } from '../hooks/useAfterFirstPaint';
import { useIsWideReader } from '../hooks/useIsWideReader';
import { useReaderTools, type ReaderTools } from '../hooks/useReaderTools';
import { useReadingLook } from '../hooks/useReadingLook';
import { useReadingProgress } from '../hooks/useReadingProgress';
import { useRecordRead } from '../hooks/useRecordRead';
import { useSavedPlace } from '../hooks/useSavedPlace';
import { useStoryPage } from '../hooks/useStoryPage';
import { isStoryEnd } from '../lib/chapterPlace';
import { languageSwitchFrom } from '../lib/languageSwitchPlace';
import { ParagraphCommentsContext } from '../lib/paragraphCommentsContext';
import { minutesLeft } from '../lib/readingTimeLeft';
import { chapterWordCount } from '../lib/storyWords';
import { toSharedChapter } from '../lib/toSharedChapter';
import { ReaderUnitContext } from '../lib/readerUnit';

import { ChapterBar } from './ChapterBar';
import { chapterCharactersPanelId } from './ChapterCharactersControl';
import { chapterContentsPanelId } from './ChapterContentsControl';
import { readingSettingsPanelId } from './ReadingSettingsControl';
import { CommentSelectionWatcher } from './CommentSelectionWatcher';
import { CopyNotice } from './CopyNotice';
import { LazyReaderSideColumn } from './LazyReaderSideColumn';
import { AboveText, ChapterTextBlock, ReadingPaper } from './ReadingPaper';

/** The reader's part for a chapter not translated yet: rare, so fetched only when needed (B08). */
const MissingTranslationNotice = lazy(async () => {
  const module = await import('./MissingTranslationNotice');
  return { default: module.MissingTranslationNotice };
});

/** About this story, the rows after the latest chapter and the comments, fetched after the text. */
const TheRestUnderThePaper = lazy(async () => {
  const module = await import('./TheRestUnderThePaper');
  return { default: module.TheRestUnderThePaper };
});

/** Reading settings' bar, fetched when Aa is first pressed (the reader budget, S1-E4-01b). */
const ReadingSettingsBar = lazy(async () => {
  const module = await import('./ReadingSettingsBar');
  return { default: module.ReadingSettingsBar };
});

/** "You stay on chapter n.", fetched only after a change of language (BOOKS B07). */
const LanguageSwitchNote = lazy(() => import('./LanguageSwitchNote'));

/**
 * The "What next" box (board B06), fetched only after the last chapter of a story, so it stays
 * out of the first download (the same budget).
 */
const WhatNext = lazy(async () => {
  const module = await import('./WhatNext');
  return { default: module.WhatNext };
});

/**
 * The chapter navigation (boards B02, B05 and B06), fetched once the text has painted: it sits at
 * the chapter's end, so it stays out of the first download (the reader's script budget,
 * scripts/check-bundle-size.ts).
 */
const ChapterNavigation = lazy(async () => {
  const module = await import('./TheRestUnderThePaper');
  return { default: module.ChapterNavigation };
});

/** Contents' place, fetched when Contents is first pressed (the same budget). */
// HISTDOC-1 (board B25): the context note and the left-rail note of a historical document, lazy
// so a reader of every other book loads nothing for them (chapterReader budget).
const HistoricalContextNote = lazy(async () => {
  const historicalModule = await import('./HistoricalContextNote');
  return { default: historicalModule.HistoricalContextNote };
});
const HistoricalSideNote = lazy(async () => {
  const historicalModule = await import('./HistoricalSideNote');
  return { default: historicalModule.HistoricalSideNote };
});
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
 * The open bar panel, Characters or Contents, in its place (the panel column or the small panel
 * under the bar from 1024 px, the bottom sheet below), or nothing while neither is open. While a place's file loads, an empty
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
 * What follows the paper: What next at the end of a story (board B06), the 728 × 90 advert
 * (S1-E12-01), the chapter navigation, the copy notice, the "Share quote" watcher, the selection's
 * Comment watcher (READER-SELECT), About this story, the rows after the latest chapter and the
 * comments (S1-E6-01).
 *
 * The copy notice and the "Share quote" watcher listen for a copy or a selection from the first
 * paint, so a reader who selects at once is never missed. The advert, the navigation and the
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
      {/* Board B06: at the end of the story, What next comes first, under the end's meta line. */}
      {hasPainted && isStoryEnd(chapter) && (
        <Suspense fallback={null}>
          <WhatNext chapter={chapter} />
        </Suspense>
      )}
      {/* Boards B02, B05 and B06: the 728 × 90 advert comes between the chapter's end and the
          navigation (S1-E12-01). */}
      {hasPainted && (
        <PageAdSlot
          pageKey="chapter"
          position={1}
          context={adContextOf(chapter)}
          className="mx-auto mt-5 flex w-full max-w-[760px] justify-center"
        />
      )}
      {hasPainted && (
        <Suspense fallback={null}>
          <ChapterNavigation chapter={chapter} story={story} />
        </Suspense>
      )}
      {/* The copy notice is for writers' stories only; a classic copies freely (CLASSIC-COPY). */}
      {!chapter.story.isClassic && <CopyNotice penName={chapter.story.writer.displayName} />}
      <QuoteShareWatcher chapter={sharedChapter} />
      <CommentSelectionWatcher />
      {hasPainted && (
        <Suspense fallback={null}>
          <TheRestUnderThePaper chapter={chapter} story={story} />
        </Suspense>
      )}
    </>
  );
}

/**
 * The page the advert rails are for, or null below 1024 px, where the boards draw none, so a
 * phone or tablet asks for nothing (WIDE-2; boards B02 and B18).
 *
 * @param chapter - the open chapter
 * @returns the rails' page, or null
 */
function useRailContext(chapter: ReaderChapter): AdPageContext | null {
  const hasRoomForRails = useMinWidth(1024);
  if (!hasRoomForRails) return null;
  return adContextOf(chapter);
}

/**
 * The row of the text column, the panel column and the two thin advert rails (boards B02, B03
 * and B18; WIDE-2). It is the reading area: the chosen paper colours it edge to edge, from under
 * the bars to the footer, behind the rails too (V82, Robert, 12 Dec 2026; board note
 * B04-ReaderSettings), and Black brings the night tokens to everything on it. Each rail draws nothing until AdSense is live, and styles/index.css places
 * every part in its grid column, so the text keeps its place whether a rail or a panel is drawn
 * or not: the left rail from 1280 px, the right one from 1024 px, and a panel in the right rail's
 * place. The text column is first in the page's order, so a screen reader reaches the chapter
 * before the panels and the adverts. It is the same element at every width, so crossing a
 * breakpoint never redraws the text (the reader's selection and place stay).
 *
 * @param props.side - the panel column, or null where there is none
 * @param props.railContext - the page for the rails' advert, or null for no rails
 * @param props.page - the paper's classes (useReadingLook): the area's class and data-theme
 * @param props.isHistorical - true for a historical document (HISTDOC-1): its side note takes the
 *   left rail
 * @returns the row
 */
function ReaderRow(props: {
  side: ReactNode;
  railContext: AdPageContext | null;
  page: ReadingLook['page'];
  isHistorical: boolean;
  children: ReactNode;
}) {
  const { side, railContext, page } = props;
  // HISTDOC-1 (board B25 frame 3): a historical document's left rail holds the side note on every
  // chapter instead of an advert; the right rail keeps its advert.
  const leftRail = props.isHistorical ? (
    <Suspense fallback={null}>
      <HistoricalSideNote />
    </Suspense>
  ) : (
    railContext !== null && <LazyRailAd context={railContext} side="left" />
  );
  return (
    <div
      data-testid="reading-area"
      className={`tmc-reader-row ${page.areaClassName}`}
      data-theme={page.dataTheme}
    >
      <div className="tmc-reader-text flex min-w-0 flex-col">{props.children}</div>
      {side}
      {leftRail}
      {railContext !== null && <LazyRailAd context={railContext} side="right" />}
    </div>
  );
}

/**
 * After a change of language (BOOKS B07, user story 2.7): brings back the paragraph the reader was
 * on and tells a screen reader the chapter stayed the same (board B07 draws no visible note), only
 * when "Read in" opened this page and the chapter's text is on screen.
 *
 * @returns the hidden note, or nothing
 */
function AfterLanguageSwitch(props: { chapter: ReaderChapter }) {
  const { chapter } = props;
  const change = languageSwitchFrom(useLocation().state);
  if (change === null || chapter.body === null) return null;
  return (
    <Suspense fallback={null}>
      <LanguageSwitchNote
        chapter={{ kind: chapter.kind, kindNumber: chapter.kindNumber }}
        block={change.block}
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
  story: StoryPageData | null;
  spot: SpotRange | null;
  look: ReadingLook;
  track: ReadingTrack;
}) {
  const { chapter, story, spot, look, track } = props;
  const sharedChapter = useMemo(() => toSharedChapter(chapter), [chapter]);
  return (
    <ReadingPaper
      look={look}
      chapter={chapter}
      story={story}
      aboveHeader={
        chapter.body !== null && (
          <AboveText
            chapter={chapter}
            spot={spot}
            savedPercent={track.savedPercent}
            placePercent={track.placePercent}
            textRef={track.textRef}
          />
        )
      }
    >
      {chapter.body !== null && (
        <SharedChapterContext.Provider value={sharedChapter}>
          <ChapterTextBlock
            chapter={chapter}
            body={chapter.body}
            textRef={track.textRef}
            look={look}
            spot={spot}
          />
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
  // Boards B03 and B18: panels open in the right-hand column from 1024 px, unless the reader set
  // "Side panel when a chapter opens" to Hidden in Settings › Reading (board J34, WIDE-1).
  const hasSideColumn = isWide && look.sidePanel;
  const [threadSlot, setThreadSlot] = useState<HTMLElement | null>(null);
  // A paragraph's notes open in the panel column only while there is one; otherwise in the sheet.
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
  };
}

/**
 * What the chapter bar's buttons show and do: Aa, Contents and, for a play, Characters.
 *
 * @param chapter - the chapter being read
 * @param tools - the reader's panels (useReaderTools)
 * @returns each button's state, or null to leave it out
 */
function useBarControls(chapter: ReaderChapter, tools: ReaderTools) {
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
  return { aa, contents, characters };
}

/**
 * What the text column holds: after a change of language the way back to the paragraph, then the
 * paper with the text and the parts under it, or for a chapter this language doesn't have yet the
 * notice of board B08 with its navigation.
 *
 * @returns the column's parts
 */
function RowText(props: {
  chapter: ReaderChapter;
  spot: SpotRange | null;
  screen: ReturnType<typeof useChapterScreen>;
}) {
  const { chapter, screen } = props;
  const { story, look, hasText, hasPainted } = screen;
  if (chapter.missingTranslation !== null) {
    // TRANSLATE-1b, board B08: a chapter this language doesn't have yet.
    return (
      <Suspense fallback={null}>
        <MissingTranslationNotice
          chapter={chapter}
          missing={chapter.missingTranslation}
          story={story}
        />
      </Suspense>
    );
  }
  return (
    <>
      <AfterLanguageSwitch chapter={chapter} />
      {chapter.story.historicalDocument && hasText && (
        <Suspense fallback={null}>
          <HistoricalContextNote isFirstChapter={chapter.number === 1} />
        </Suspense>
      )}
      <PaperWithText
        chapter={chapter}
        story={story}
        spot={props.spot}
        look={look}
        track={screen.track}
      />
      {hasText && <UnderThePaper chapter={chapter} story={story} hasPainted={hasPainted} />}
    </>
  );
}

/**
 * Renders the chapter; `spot` is the shared passage, if any (S1-E4-11).
 *
 * @returns the bar, the row with the text, its panel column and rails, and the floating parts
 */
export function ChapterReading(props: { chapter: ReaderChapter; spot: SpotRange | null }) {
  const { chapter } = props;
  const { t } = useTranslation('reading');
  const screen = useChapterScreen(chapter);
  const { hasText, look, isWide, hasSideColumn, tools, story } = screen;
  const panel = <ToolPanel chapter={chapter} story={story} screen={screen} />;
  const side = hasSideColumn ? (
    <LazyReaderSideColumn onThreadSlot={screen.setThreadSlot} panel={panel} />
  ) : null;
  const { aa, contents, characters } = useBarControls(chapter, tools);
  const railContext = useRailContext(chapter);
  return (
    // Board B19: a Poetry story's parts are poems ("Poem 3 of 8"), once the story's facts are in.
    <ReaderUnitContext.Provider value={chapterUnitOf(story?.categorySlug ?? '')}>
      {/* A chapter not translated yet names the page itself (MissingTranslationNotice). */}
      {chapter.missingTranslation === null && (
        <title>
          {t('reader.documentTitle', { chapter: chapter.title, story: chapter.story.title })}
        </title>
      )}
      <ChapterBar
        chapter={chapter}
        minutesLeft={screen.barMinutes}
        words={chapterWordCount(story, chapter.code)}
        progress={screen.track.progress}
        settings={aa}
        contents={contents}
        characters={characters}
        settingsBar={<SettingsBarWhenOpen chapter={chapter} screen={screen} />}
      />
      {/* WIDE-1: with the panel column switched off, panels open as a small panel under the bar. */}
      {isWide && !hasSideColumn && <div className="tmc-reader-popover">{panel}</div>}
      <ParagraphCommentsContext.Provider value={tools.paragraphComments}>
        <ReaderRow
          side={side}
          railContext={railContext}
          page={look.page}
          isHistorical={Boolean(chapter.story.historicalDocument)}
        >
          <RowText chapter={chapter} spot={props.spot} screen={screen} />
        </ReaderRow>
      </ParagraphCommentsContext.Provider>
      {!isWide && panel}
      {hasText && look.timeLeft === 'page' && (
        <Suspense fallback={null}>
          <ReadingTimeLeft minutesToRead={chapter.minutesToRead} progress={screen.track.progress} />
        </Suspense>
      )}
    </ReaderUnitContext.Provider>
  );
}
