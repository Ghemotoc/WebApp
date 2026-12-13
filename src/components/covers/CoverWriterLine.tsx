/**
 * CoverWriterLine: the writer under the title on a cover's words (canvas V92, kit/ag.css .cv b
 * .lby): a short raspberry line, then the pen name, @username or a classic's author in Inter 400.
 *
 * The name always fits and never splits inside a word (Robert, 13 Dec 2026, after "Shakespear / e"
 * broke on a phone): coverWriterFit() steps its size down until the longest word fits a line and
 * the name fits two, and a name of one word (an @username) stays on one line, cut with "…" only
 * if even the smallest size can't hold it (index.css .cover-words-by). The space before it keeps
 * the title and the writer apart in the text a screen reader or a voice user's link name reads
 * ("Title Pen"), not "TitlePen" (WCAG 2.5.3).
 * Who uses it: DrawnCover's three looks and StoryCoverArt's paper label on a Picture cover.
 * What it calls: coverWriterFit.
 */
import type { CSSProperties } from 'react';

import { coverWriterFit, type CoverTitleLook } from '@/lib/cover-title';

/** What the line needs. */
export interface CoverWriterLineProps {
  /** The name to draw; nothing is drawn when it is missing or blank. */
  penName?: string;
  /** Where the cover sets its words, for the room the name has. */
  look: CoverTitleLook;
}

/**
 * Renders the writer line.
 *
 * @returns the line, or nothing when the place passes no writer
 */
export function CoverWriterLine({ penName, look }: CoverWriterLineProps) {
  if (penName === undefined || penName.trim() === '') return null;
  const name = penName.trim();
  // The size step the CSS reads, and whether the name is one word (kept on one line).
  const fitStyle = { '--writer-fit': String(coverWriterFit(name, look)) } as CSSProperties;
  const isOneWord = !/\s/.test(name);
  return (
    <>
      {' '}
      <span
        className="cover-words-by"
        data-one-word={isOneWord ? 'true' : undefined}
        style={fitStyle}
      >
        {name}
      </span>
    </>
  );
}
