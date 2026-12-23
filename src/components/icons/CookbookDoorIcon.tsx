/**
 * CookbookDoorIcon: the line icon on each genre door under the Cookbooks and guides shelf on Read
 * (COOK-4e, board K06): a pot for Cookery and Food and drink, a spanner for Crafts and making and
 * a house for Home and garden.
 *
 * Why its own file: only the Read page's doors need these, so they travel with that page instead
 * of ActionIcon, which the bundle every page loads carries (scripts/check-bundle-size.ts).
 * Same drawing rules as NavIcon and ActionIcon: a 24 px grid, a 1.8 px stroke in the current text
 * colour, hidden from screen readers because the door's genre name carries the words.
 * Who uses it: src/features/discovery/components/CookbookShelf.tsx.
 */
import type { ReactNode, SVGProps } from 'react';

/** The doors' icons. */
export type CookbookDoorIconName = 'pot' | 'tool' | 'home';

/** Each icon's drawing, in a 24 by 24 box, as board K06 draws it. */
const drawings: Record<CookbookDoorIconName, ReactNode> = {
  // A cooking pot with a lid line, two handles and a knob.
  pot: (
    <>
      <path d="M5 10h14v7a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3z" />
      <path d="M3 10h18M5 12H3M21 12h-2M10 7h4" />
    </>
  ),
  // A spanner.
  tool: (
    <path d="M14.5 4a4.5 4.5 0 0 0-4.2 6.1L4 16.4 7.6 20l6.3-6.3A4.5 4.5 0 0 0 20 9.5l-2.7 2.7-3-1-1-3L16 5.5a4.5 4.5 0 0 0-1.5-.5z" />
  ),
  // A house: a roof and walls (the same drawing as ActionIcon's home).
  home: (
    <>
      <path d="M4 11 12 4l8 7" />
      <path d="M6 10v10h12V10" />
    </>
  ),
};

/**
 * Draws one door icon at the size given (default 24 px, the board's) in the current text colour.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function CookbookDoorIcon({
  name,
  size = 24,
  ...svgProps
}: SVGProps<SVGSVGElement> & { name: CookbookDoorIconName; size?: number }) {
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
