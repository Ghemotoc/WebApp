/**
 * GuideAreaIcon: the line icon on each area card of the Guides home (NEWLOOK-4d, board A11 of the
 * website new look): a spark for a start, two people for characters, an open book for scenes, a
 * list for serial writing, quote marks for poems and plays, and a paper plane for edit and share.
 *
 * Why its own file: only the guide pages and the staff guide editor need these six, so they travel
 * with those pages instead of the bundle every page loads (NavIcon).
 * Same drawing rules as NavIcon and ActionIcon: a 24 px grid, a 1.8 px stroke in the current text
 * colour, hidden from screen readers because the card's title carries the words.
 * Who uses it: GuideAreaCards (Guides home) and GuideCard (the folded "page" on every guide card).
 * The area names are guideAreaIcons in src/schemas/guides.ts, which the CMS content keeps.
 */
import type { SVGProps } from 'react';

import type { GuideAreaIconName } from '@/schemas/guides';

/**
 * The area icons staff can pick, plus "page": the folded page every guide card shows (boards A13
 * "Next" and A15 .gcard), which is never an area's icon.
 */
type GuideIconName = GuideAreaIconName | 'page';

/** Each icon's drawing, in a 24 by 24 box, as boards A11, A13 and A15 draw it. */
const drawings: Record<GuideIconName, React.ReactNode> = {
  // A four-point spark with a small plus: beginnings.
  spark: (
    <>
      <path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
      <path d="M19 17v4" />
      <path d="M17 19h4" />
    </>
  ),
  // Two people: characters.
  people: (
    <>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20c.8-3.5 3.3-5.5 6.5-5.5s5.7 2 6.5 5.5" />
      <circle cx="17" cy="9" r="2.5" />
      <path d="M17 14.5c2.4.2 4 1.8 4.5 4.5" />
    </>
  ),
  // An open book: scenes and structure.
  book: (
    <>
      <path d="M3 4h18v16H3z" />
      <path d="M12 4v16" />
    </>
  ),
  // A list: chapters one after another.
  list: (
    <>
      <path d="M9 6h12" />
      <path d="M9 12h12" />
      <path d="M9 18h12" />
      <path d="M4 6h1" />
      <path d="M4 12h1" />
      <path d="M4 18h1" />
    </>
  ),
  // Quote marks: poems, plays and non-fiction.
  quote: (
    <>
      <path d="M10 7H6a2 2 0 0 0-2 2v3h6V7z" />
      <path d="M10 12c0 3-1.5 5-5 5" />
      <path d="M20 7h-4a2 2 0 0 0-2 2v3h6V7z" />
      <path d="M20 12c0 3-1.5 5-5 5" />
    </>
  ),
  // A paper plane: edit and share.
  send: (
    <>
      <path d="M4 12 20 4l-6 16-3-7z" />
      <path d="m11 13 9-9" />
    </>
  ),
  // A page with a folded corner and two lines: one guide.
  page: (
    <>
      <path d="M6 3h9l4 4v14H6z" />
      <path d="M14 3v5h5" />
      <path d="M9 13h7" />
      <path d="M9 17h5" />
    </>
  ),
};

/**
 * Draws one area icon at the size given (default 22 px, the board's) in the current text colour.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function GuideAreaIcon({
  name,
  size = 22,
  ...svgProps
}: SVGProps<SVGSVGElement> & { name: GuideIconName; size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      {drawings[name]}
    </svg>
  );
}
