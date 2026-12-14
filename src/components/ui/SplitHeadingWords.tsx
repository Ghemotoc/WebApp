/**
 * SplitHeadingWords: the words of a section heading that sits in its own column beside a FAQ, a
 * form or another widget, broken into balanced lines of at most three words (SPLIT-HEADINGS;
 * DESIGN canvas Version 107; Robert, 14 Dec 2026, 09:05 and 09:08 UTC).
 *
 * The breaks show only from the width where the layout splits into columns (`lg`, 1024 px). Below
 * it the heading runs the full width like any other, so the breaks are hidden and the words wrap as
 * usual. Screen readers read the heading as one line of words either way.
 *
 * Who calls it: the split-column headings of the home page's questions (WebsiteHomePage), the
 * landing pages' questions (LandingQuestions), the first-chapter block (FirstChapterBlock) and the
 * try-it editor block (TryEditorBlock). It calls splitHeadingLines (src/lib/splitHeadingLines.ts).
 */
import { Fragment } from 'react';
import { splitHeadingLines } from '@/lib/splitHeadingLines';

/**
 * Renders the heading's words with a line break between the balanced lines, shown from 1024 px.
 * Put it inside the heading element (h2), which keeps its own type style.
 *
 * @param heading - the heading's words as written (from the CMS or a locale file)
 * @returns the words with hidden-below-1024-px line breaks between the lines
 */
export function SplitHeadingWords({ heading }: { heading: string }) {
  const lines = splitHeadingLines(heading);
  return (
    <>
      {lines.map((line, position) => (
        <Fragment key={`${String(position)}-${line}`}>
          {/* A space keeps the words apart where the break is hidden (phones and tablets). */}
          {position > 0 && ' '}
          {position > 0 && <br className="hidden lg:inline" />}
          {line}
        </Fragment>
      ))}
    </>
  );
}
