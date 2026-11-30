/**
 * ChapterBar: the slim glass bar that floats over a chapter as the reader scrolls (story
 * S1-E4-01a; the simplified design, bundle CALM-5; design handover Step 2, "The chapter bar";
 * design system FocusBar; boards New-Reader and New-PhoneReader).
 *
 * Layout, as board B02 draws it (user story 2.2): Back (a round button named "Back to <story>"),
 * the story's title with the meta line "Chapter 14 of 15 · 3 min left" under it, centred, then
 * Contents (the chapter list in a panel, ChapterContentsControl), Aa (Reading settings, for a
 * signed-in reader) and, from 768 px, a quiet "Next chapter". A story in several languages keeps
 * its "Read in" switch before Contents from 768 px (TRANSLATE-1b); on phones the switch has a row
 * of its own under the bar, so the title stays readable (board B07, BOOKS B07). The title and the meta line end in an
 * ellipsis when long, and the title block runs the bar's whole free width (max-w-none: the 66ch
 * paragraph limit of design books item 12 is for reading text, not a bar).
 * Time left (handover Step 4, points 11 and 12): while the reader keeps it "In the bar", the meta
 * line ends with the minutes and counts down as they scroll (minutesLeft() from
 * lib/readingTimeLeft.ts, the same as the pill), and drops them once the last line is on screen.
 * It is not a live region, so screen readers aren't interrupted. The minutes are the progress, so
 * there is no progress line. Previous lives in the chapter navigation under the paper; Contents
 * came back in user story 2.2 ("Kept from today's reader: Contents in the bar").
 * Where it sits: sticky, under the website's top bar from 1024 px; on phones and tablets it is
 * the only bar while reading (the shell draws no header of its own, useReaderOwnsHeader), 12 px
 * from each edge and clear of the notch.
 * A play with a cast (LAYOUTS-3; board B16-ReaderPlay) adds Characters, the people button,
 * before Contents (ChapterCharactersControl).
 * From 1280 px the Side panel button sits before Aa (WIDE-1; board B18-ReaderWide): it hides or
 * shows the reader's side column (SidePanelControl, fetched only then through LazySidePanelControl,
 * so the reader's first download stays within its budget).
 * Who uses it: ChapterReaderPage. What it calls: ChapterCharactersControl,
 * ChapterContentsControl, LazySidePanelControl, ReadingSettingsControl and ReadInSwitch; the rest
 * are links.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { usePageOwnsNarrowHeader } from '@/app/shell/pageHeaderContext';

import type { ReaderChapter } from '../api/chapter';
import { chapterPlaceText } from '../lib/chapterPlace';

import {
  ChapterCharactersControl,
  type ChapterCharactersControlProps,
} from './ChapterCharactersControl';
import { ChapterContentsControl, type ChapterContentsControlProps } from './ChapterContentsControl';
import { LazyReadInSwitch } from './LazyReadInSwitch';
import { BackArrowIcon, ForwardArrowIcon } from './ReaderIcons';
import { ReadingSettingsControl, type ReadingSettingsControlProps } from './ReadingSettingsControl';
import { LazySidePanelControl } from './LazySidePanelControl';
import type { SidePanelControlProps } from './SidePanelControl';
import { languageAttributes } from '@/lib/text-direction';

/** What the bar needs. */
export interface ChapterBarProps {
  chapter: ReaderChapter;
  /** The minutes left to show at the end of the meta line, or null to show none. */
  minutesLeft: number | null;
  /** Aa's state and what it does, or null to leave Aa out (visitors, a missing translation). */
  settings: ReadingSettingsControlProps | null;
  /** Contents' state and what it does, or null to leave it out (a story of one chapter). */
  contents?: ChapterContentsControlProps | null;
  /** Characters' state and what it does, or null to leave it out (anything but a play with a cast). */
  characters?: ChapterCharactersControlProps | null;
  /** The side panel's state and its toggle, or null below 1280 px, where there is none (WIDE-1). */
  sidePanel?: SidePanelControlProps | null;
}

/** The round 44 px quiet icon button's classes, shared by Back. */
const iconButton =
  'inline-flex size-11 shrink-0 items-center justify-center rounded-full text-ink-heading no-underline hover:bg-tint';

/**
 * The meta line under the title: "Chapter 14 of 15", then " · 3 min left" while there are
 * minutes to show.
 *
 * @param chapter - the chapter being read
 * @param minutesLeft - the minutes left, or null
 * @returns the line's words
 */
function useMetaLine(chapter: ReaderChapter, minutesLeft: number | null): string {
  const { t } = useTranslation('reading');
  const where = chapterPlaceText(t, chapter.number, chapter.lastChapterNumber);
  if (minutesLeft === null) return where;
  return `${where} · ${t('reader.minutesLeft', { count: minutesLeft })}`;
}

/**
 * The bar's panel buttons, in the board's order: Characters (a play), Contents, Side panel (from
 * 1280 px, WIDE-1, board B18), then Aa.
 *
 * @param props - each button's state, or null to leave it out
 * @returns the buttons
 */
function PanelButtons(
  props: Pick<ChapterBarProps, 'settings' | 'contents' | 'characters' | 'sidePanel'>,
) {
  const { settings, contents = null, characters = null, sidePanel = null } = props;
  return (
    <>
      {characters !== null && <ChapterCharactersControl {...characters} />}
      {contents !== null && <ChapterContentsControl {...contents} />}
      {sidePanel !== null && <LazySidePanelControl {...sidePanel} />}
      {settings !== null && <ReadingSettingsControl {...settings} />}
    </>
  );
}

/**
 * Renders the bar.
 *
 * @returns the floating glass bar
 */
export function ChapterBar(props: ChapterBarProps) {
  const { chapter, minutesLeft } = props;
  const { t } = useTranslation('reading');
  const storyAddress = `/s/${chapter.story.slug}`;
  const metaLine = useMetaLine(chapter, minutesLeft);
  // On phones and tablets this is the only bar while reading (handover Step 2).
  usePageOwnsNarrowHeader();
  return (
    <>
      <nav
        aria-label={t('reader.chapterBar')}
        data-testid="chapter-bar"
        className="tmc-chapter-bar glass-float sticky z-20 flex items-center gap-1 rounded-full p-2"
      >
        {/* Back to the story page, which lists every chapter. */}
        <Link
          to={storyAddress}
          aria-label={t('reader.backTo', { story: chapter.story.title })}
          className={iconButton}
        >
          <BackArrowIcon />
        </Link>
        {/* The title in the story's own language, so a screen reader says it right (WCAG 3.1.2). */}
        <p className="m-0 max-w-none min-w-0 flex-1 text-center type-body leading-5 font-semibold text-ink-heading">
          <span {...languageAttributes(chapter.story.languageCode)} className="block truncate">
            {chapter.story.title}
          </span>
          <span
            data-testid="chapter-bar-meta"
            className="block truncate type-meta leading-[18px] font-normal text-ink-muted"
          >
            {metaLine}
          </span>
        </p>
        {/* TRANSLATE-1b: nothing for a story in one language (Robert, 16 Nov 2026). From 768 px
          it sits in the bar; on phones it has a row of its own below (board B07). */}
        <div className="hidden md:block">
          <LazyReadInSwitch editions={chapter.editions} chapterNumber={chapter.number} />
        </div>
        <PanelButtons {...props} />
        {/* A quiet Next chapter ends the bar from 768 px; phones keep three controls. */}
        {chapter.nextCode !== null && (
          <Link
            to={`${storyAddress}/${chapter.nextCode}`}
            className="hidden h-11 shrink-0 items-center gap-2 rounded-full button-glass px-4 type-body font-semibold no-underline md:inline-flex"
          >
            {t('reader.next')}
            <ForwardArrowIcon />
          </Link>
        )}
      </nav>
      {/* Board B07 at 390 px: under 768 px the bar keeps the title readable, so "Read in" sits on
        its own row under the bar, at the right. */}
      {chapter.editions.length > 1 && (
        <div className="mt-4 flex justify-end md:hidden">
          <LazyReadInSwitch editions={chapter.editions} chapterNumber={chapter.number} />
        </div>
      )}
    </>
  );
}
