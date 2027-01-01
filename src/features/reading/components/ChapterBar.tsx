/**
 * ChapterBar: the reader's own bar, the only bar while reading (story S1-E4-01a; bundle CALM-5;
 * redrawn to board B02 in NEWLOOK-5b, kit `.rbar` and `.rprog`).
 *
 * A 64 px band on the hero fill across the whole window, 48 px in from each side: a quiet
 * "Story" button back to the story page, then, centred, the story's title in semibold with
 * " · Chapter 15 of 15 · 2,480 words · 12 min left" in the meta type (the chapter's words since
 * V85, Robert, 12 Dec 2026, board B04), then the quiet buttons Characters (a play
 * with a cast, LAYOUTS-3, board B16), Aa (Reading settings), Contents (the chapter list) and
 * Report (the chapter, S1-E10-01). On a phone Report and Characters stand in a three dots menu, so
 * the buttons keep to one line (ChapterBarMenu, S1-E4-16). A story in several languages keeps its "Read in" switch
 * before them (TRANSLATE-1b, board B07). Under the band a 4 px line in the box line colour fills
 * with raspberry as the reader goes through the chapter (`.rprog`); it is drawn for the eye only,
 * because the minutes in the meta line already say it in words.
 * Time left (handover Step 4, points 11 and 12): while the reader keeps it "In the bar", the meta
 * line ends with the minutes and counts down as they scroll (minutesLeft() from
 * lib/readingTimeLeft.ts), and drops them once the last line is on screen. It is not a live
 * region, so screen readers aren't interrupted.
 * Where it sits: sticky at the top of the window. The website's top bar steps aside while it is
 * on screen, at every width (usePageOwnsEveryHeader), as board B02 draws the reader.
 * The board draws no Side panel button (the WIDE-1 button left the bar in NEWLOOK-5b): whether
 * panels open in the right column or under the bar is the "Side panel" row of Settings › Reading
 * (board J34).
 * Who uses it: ChapterReading. What it calls: ChapterCharactersControl, ChapterContentsControl,
 * ChapterBarMenu, ReadingSettingsControl, ReadInSwitch, ReportButton and wordCountText (lib/storyWords.ts).
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { usePageOwnsEveryHeader } from '@/app/shell/pageHeaderContext';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { chapterPhrase } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';
import { cn } from '@/lib/utils';

import type { ReaderChapter } from '../api/chapter';
import { chapterPlaceText } from '../lib/chapterPlace';
import { wordCountText } from '../lib/storyWords';
import { useReaderUnit } from '../lib/readerUnit';

import { ChapterBarMenu } from './ChapterBarMenu';
import {
  ChapterCharactersControl,
  type ChapterCharactersControlProps,
} from './ChapterCharactersControl';
import { ChapterContentsControl, type ChapterContentsControlProps } from './ChapterContentsControl';
import { LazyReadInSwitch } from './LazyReadInSwitch';
import { ReadingSettingsControl, type ReadingSettingsControlProps } from './ReadingSettingsControl';
import { languageAttributes } from '@/lib/text-direction';

/** What the bar needs. */
export interface ChapterBarProps {
  chapter: ReaderChapter;
  /** The minutes left to show at the end of the meta line, or null to show none. */
  minutesLeft: number | null;
  /**
   * The chapter's published words, shown before the minutes (V85, board B04), or null while the
   * story page's chapter list loads or when the chapter has no count.
   */
  words?: number | null;
  /** How far through the chapter the reader is, 0 to 100, for the line under the bar. */
  progress: number;
  /** Aa's state and what it does, or null to leave Aa out (visitors, a missing translation). */
  settings: ReadingSettingsControlProps | null;
  /** Contents' state and what it does, or null to leave it out (a story of one chapter). */
  contents?: ChapterContentsControlProps | null;
  /** Characters' state and what it does, or null to leave it out (anything but a play with a cast). */
  characters?: ChapterCharactersControlProps | null;
  /** The settings bar Aa opens, drawn under the progress line while it is open (board B04). */
  settingsBar?: ReactNode;
}

/**
 * The meta line beside the title: "Chapter 14 of 15", then " · 2,480 words" once the chapter's
 * words are known (V85, board B04), then " · 3 min left" while there are minutes to show; or
 * " · not in English yet" for a chapter not translated yet (board B08).
 *
 * @param chapter - the chapter being read
 * @param minutesLeft - the minutes left, or null
 * @param words - the chapter's published words, or null
 * @returns the line's words
 */
function useMetaLine(
  chapter: ReaderChapter,
  minutesLeft: number | null,
  words: number | null,
): string {
  const { t, i18n } = useTranslation('reading');
  const where = chapterPlaceText(t, chapter, useReaderUnit());
  // Board B08: a chapter this language doesn't have yet says so ("· not in English yet").
  if (chapter.missingTranslation !== null) {
    const language = languageNameIn(chapter.story.languageCode, i18n.language);
    return `${where} · ${t('reader.notInLanguageYet', { language })}`;
  }
  // Step 1: the place, then the words when the chapter list has them (V85).
  const parts = [where];
  if (words !== null) parts.push(wordCountText(t, words, i18n.language));
  // Step 2: the minutes left while the reader keeps them in the bar.
  if (minutesLeft !== null) parts.push(t('reader.minutesLeft', { count: minutesLeft }));
  return parts.join(' · ');
}

/**
 * The bar's panel buttons, in the board's order: Characters (a play, board B16), Aa, then
 * Contents.
 *
 * @param props - each button's state, or null to leave it out
 * @returns the buttons
 */
function PanelButtons(props: Pick<ChapterBarProps, 'settings' | 'contents' | 'characters'>) {
  const { settings, contents = null, characters = null } = props;
  return (
    <>
      {/* On a phone Characters is a line in the three dots menu (BarEnd). */}
      {characters !== null && (
        <div className="max-[600px]:hidden">
          <ChapterCharactersControl {...characters} />
        </div>
      )}
      {settings !== null && <ReadingSettingsControl {...settings} />}
      {contents !== null && <ChapterContentsControl {...contents} />}
    </>
  );
}

/**
 * The bar's last buttons: Report (S1-E10-01; reportable type "chapter") from 600 px, and on a phone
 * the three dots that hold Report and a play's Characters (S1-E4-16).
 *
 * @param props.isMissing - true for a chapter not translated yet: there is no text to report (B08)
 * @returns the button and the menu; the style sheet shows one of them
 */
function BarEnd({
  chapter,
  characters,
  isMissing,
}: Pick<ChapterBarProps, 'chapter' | 'characters'> & { isMissing: boolean }) {
  const { t } = useTranslation('reading');
  const label = chapterPhrase(
    t,
    chapter,
    { numbered: 'reader.reportLabel', named: 'reader.reportLabelNamed' },
    { story: chapter.story.title },
  );
  return (
    <>
      {!isMissing && (
        <div className="max-[600px]:hidden">
          <ReportButton
            look="quiet"
            itemType="chapter"
            itemReference={chapter.id}
            itemLabel={label}
          />
        </div>
      )}
      <ChapterBarMenu
        chapter={chapter}
        reportLabel={isMissing ? null : label}
        characters={characters ?? null}
      />
    </>
  );
}

/**
 * The 4 px line under the bar that fills as the reader goes (kit `.rprog`).
 *
 * @param props.progress - how far through the chapter, 0 to 100
 * @returns the line
 */
function ProgressLine({ progress }: { progress: number }) {
  return (
    // For the eye only: the meta line says the minutes left in words.
    <div aria-hidden="true" className="h-1 bg-border">
      <div className="h-1 bg-link" style={{ width: `${progress}%` }} />
    </div>
  );
}

/**
 * "‹ Story", back to the story page, which lists every chapter. Its name starts with the words
 * "Back to" and holds the visible "story" (WCAG 2.5.3).
 *
 * @param props.slug - the story's address
 * @returns the link
 */
function BackToStory({ slug }: { slug: string }) {
  const { t } = useTranslation('reading');
  return (
    <Link
      to={`/s/${slug}`}
      aria-label={t('reader.backToStoryPage')}
      className={buttonClassName({ variant: 'secondary', size: 'md' }, 'shrink-0 gap-1')}
    >
      <span aria-hidden="true">‹</span>
      {t('reader.storyButton')}
    </Link>
  );
}

/**
 * Renders the bar.
 *
 * @returns the band, its line and, on phones, the "Read in" row
 */
export function ChapterBar(props: ChapterBarProps) {
  const { chapter, minutesLeft, progress } = props;
  const { t } = useTranslation('reading');
  const metaLine = useMetaLine(chapter, minutesLeft, props.words ?? null);
  const isMissing = chapter.missingTranslation !== null;
  // Board B02: the reader's bar is the only bar while reading, at every width.
  usePageOwnsEveryHeader();
  return (
    // -mt: the page column's top padding (ChapterReaderPage) is for the pages with no bar; the
    // band starts right at the top of the window.
    <div className="tmc-chapter-bar sticky z-20 -mt-3 lg:-mt-6">
      <nav
        aria-label={t('reader.chapterBar')}
        data-testid="chapter-bar"
        // Board B02 draws the desktop bar: 64 px, 16 px gaps, 48 px at the sides. Below 768 px
        // (rule 21: nothing scrolls sideways) the buttons wrap and the title takes a line of its
        // own under them.
        // On a phone the buttons are narrower, so the four of them keep to one line in the ten
        // languages (S1-E4-16): 12 px at a word's sides, and 8 px with less space between them under
        // 360 px. The longest line is French, "‹ Histoire, Aa, Sommaire, …".
        className={cn(
          'flex min-h-16 flex-wrap items-center gap-2 bg-hero px-4 py-2 md:h-16 md:flex-nowrap md:gap-4 md:px-12 md:py-0',
          'max-[600px]:[&>a]:px-3 max-[600px]:[&>button]:px-3',
          'max-[360px]:gap-1 max-[360px]:[&>a]:px-2 max-[360px]:[&>button]:px-2',
        )}
      >
        <BackToStory slug={chapter.story.slug} />
        {/* The title in the story's own language, so a screen reader says it right (WCAG 3.1.2). */}
        <span aria-hidden="true" className="grow md:hidden" />
        <p className="order-last m-0 max-w-none min-w-0 basis-full truncate text-ink md:order-none md:flex-1 md:basis-auto md:text-center">
          <span {...languageAttributes(chapter.story.languageCode)} className="font-semibold">
            {chapter.story.title}
          </span>{' '}
          <span data-testid="chapter-bar-meta" className="type-meta text-ink-muted">
            · {metaLine}
          </span>
        </p>
        {/* TRANSLATE-1b: nothing for a story in one language (Robert, 16 Nov 2026). From 768 px
          it sits in the bar; on phones it has a row of its own below (board B07). */}
        {/* Board B08 draws neither the switch nor Report for a chapter not translated yet: the
          box offers the original, and there is no text to report. */}
        {!isMissing && (
          <div className="hidden md:block">
            <LazyReadInSwitch editions={chapter.editions} chapterNumber={chapter.number} />
          </div>
        )}
        <PanelButtons {...props} />
        <BarEnd chapter={chapter} characters={props.characters} isMissing={isMissing} />
      </nav>
      <ProgressLine progress={progress} />
      {/* Board B04: Aa's settings open as a second bar under the progress line. */}
      {props.settingsBar}
      {/* Board B07 at 390 px: under 768 px the bar keeps the title readable, so "Read in" sits on
        its own row under the bar, at the right. */}
      {chapter.editions.length > 1 && !isMissing && (
        <div className="mt-4 flex justify-end md:hidden">
          <LazyReadInSwitch editions={chapter.editions} chapterNumber={chapter.number} />
        </div>
      )}
    </div>
  );
}
