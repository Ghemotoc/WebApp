/**
 * useReadingLook: what the chapter text looks like for this reader (story S1-E4-02).
 *
 * It joins the reader's saved settings (useReadingSettings) with the device's own text size,
 * read once when the chapter opens, and returns the values ChapterReading puts on the page: CSS
 * variables for the text, the column's width and the paper (the reading area's colour and the
 * chapter column's class; V82). The paper is the chapter's
 * (useChapterPaper), so Night by the clock and a paper picked by hand apply (IDEAS-1 part a;
 * BOOKS B04).
 * Who calls it: ChapterReading in ChapterReaderPage.
 * What it calls: useReadingSettings, useChapterPaper and lib/readingStyle.ts.
 */
import { useState, type CSSProperties } from 'react';

import type { ReadingPaper } from '../api/readingSettings';
import {
  deviceTextSize,
  readingColumnWidth,
  readingTextStyle,
  readRootFontSize,
} from '../lib/readingStyle';

import { useChapterPaper } from './useChapterPaper';
import { useReadingSettings } from './useReadingSettings';

/** A paper's classes and, for Black, the night tokens. */
export interface ReadingPage {
  /** The chapter column's class (tmc-reading-page and its paper), also Settings › Reading's preview's. */
  className: string;
  /** The reading area's class (tmc-reading-area and its paper): the row under the bars it colours. */
  areaClassName: string;
  dataTheme: 'night' | undefined;
}

/**
 * The classes for a paper (BOOKS B04, board B04-ReaderSettings; colours from DESIGN, 24 Nov 2026;
 * V82, Robert, 12 Dec 2026): the paper colours the whole reading area under the bars, edge to
 * edge and behind the advert rails, and the text sits in no inner box (index.css,
 * tmc-reading-area and tmc-reading-page). White is #FFFFFF, Sepia the story paper (#FFFBF2), Grey
 * #EDEDED, and Black the story paper inside the night tokens (#141416), so it is the dark paper
 * with light text. With the site's Night mode on, every paper turns dark ("Turns the whole page
 * dark, paper included"), because White, Sepia and Grey apply by day only.
 *
 * @param paper - the chapter's paper
 * @returns the column's class, the area's class and the data-theme value
 */
export function readingPageFor(paper: ReadingPaper): ReadingPage {
  if (paper === 'black') {
    return {
      className: 'tmc-reading-page tmc-reading-page--paper',
      areaClassName: 'tmc-reading-area tmc-reading-area--black',
      dataTheme: 'night',
    };
  }
  return {
    className: `tmc-reading-page tmc-reading-page--${paper}`,
    areaClassName: `tmc-reading-area tmc-reading-area--${paper}`,
    dataTheme: undefined,
  };
}

/**
 * Works out the look.
 *
 * @param chapterCode - the open chapter, whose paper may come from the clock or a pick by hand
 * @returns textVariables (a style with the CSS variables), font (the reader's font), columnWidth
 *   (px), page (the paper's
 *   classes), deviceSize (the size that follows the device), isSignedIn and hasRuler (the reading
 *   ruler is on), timeLeft (where the minutes left show, CALM-5) and sidePanel (whether the side
 *   column shows from 1280 px, WIDE-1)
 */
export function useReadingLook(chapterCode: string) {
  const { settings, isSignedIn } = useReadingSettings();
  const { paper } = useChapterPaper(settings, chapterCode);
  // The device's size is read once: it changes only when the reader changes their device setting.
  // Phones start at 17 px and wider windows at 20 px (CALM-5, handover Step 3).
  const [deviceSize] = useState(() => deviceTextSize(readRootFontSize(), window.innerWidth));
  const textStyle = readingTextStyle(settings, deviceSize);
  const textVariables = {
    '--reading-font-family': textStyle.fontFamily,
    '--reading-font-size': textStyle.fontSize,
    '--reading-line-height': String(textStyle.lineHeight),
    '--reading-letter-spacing': textStyle.letterSpacing,
  } as CSSProperties;
  return {
    textVariables,
    // FONTS-SCRIPTS: the paper names the font, so the story font can be worked out on the text
    // itself, where its language is (index.css, [data-reading-font='serif']).
    font: settings.font,
    columnWidth: readingColumnWidth(settings.lineWidth),
    page: readingPageFor(paper),
    deviceSize,
    isSignedIn,
    hasRuler: settings.readingRuler,
    // Where the minutes left show (CALM-5): the bar unless the reader picked On the page.
    timeLeft: settings.timeLeft,
    // WIDE-1: whether the side column shows beside the paper from 1280 px.
    sidePanel: settings.sidePanel,
  };
}
