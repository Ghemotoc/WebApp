/**
 * StaffMenuIcon: the line icons of the staff side menu's folded rail and its Fold button (story
 * S1-E11-41; drawn as on the staff canvas Menu board: 24 px grid, 1.8 px rounded strokes in the
 * current text colour).
 *
 * No doodles anywhere (CLAUDE.md rule 16): plain line icons, each always beside a written label or
 * inside a button with an accessible name. Decorative: hidden from screen readers.
 * Who uses it: src/features/staff/components/StaffMenuRail.tsx and StaffSideMenu.tsx. Kept apart
 * from NavIcon so the member pages, the chapter reader included, never load these drawings.
 * What it calls: nothing.
 */
import type { SVGProps } from 'react';

/** The drawing of each icon, as SVG paths on a 24 px grid. */
const drawings = {
  // Safety: a shield with a tick.
  safety: (
    <>
      <path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z" />
      <path d="M9 12l2 2 4-4" />
    </>
  ),
  // People: two people.
  people: (
    <>
      <path d="M3 20c0-3 3-5 6-5s6 2 6 5" />
      <path d="M9 12a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z" />
      <path d="M16 5a3 3 0 0 1 0 6M21 20c0-2-1.5-3.5-4-4.5" />
    </>
  ),
  // Content: a closed book.
  content: (
    <>
      <path d="M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2z" />
      <path d="M4 19V5" />
      <path d="M8 7h7" />
    </>
  ),
  // Community: two speech bubbles (NEWLOOK-14: featured stories, contests, the Writers' hub and
  // the forums).
  community: (
    <>
      <path d="M3 5h12v8H8l-4 3v-3H3z" />
      <path d="M17 9h4v8h-1v3l-4-3h-5v-2" />
    </>
  ),
  // Website: a globe.
  website: (
    <>
      <path d="M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z" />
      <path d="M3 12h18" />
      <path d="M12 3c3 3 3 15 0 18-3-3-3-15 0-18" />
    </>
  ),
  // System: three sliders.
  system: (
    <>
      <path d="M4 6h9M17 6h3M4 12h3M11 12h9M4 18h11M19 18h1" />
      <path d="M15 4v4M9 10v4M17 16v4" />
    </>
  ),
  // Fold menu: an edge with an arrow pointing to it.
  fold: (
    <>
      <path d="M4 4v16" />
      <path d="m15 6-6 6 6 6" />
    </>
  ),
  // Open the menu: the same, pointing away.
  unfold: (
    <>
      <path d="M20 4v16" />
      <path d="m9 6 6 6-6 6" />
    </>
  ),
} as const;

/** The icons there are. */
export type StaffMenuIconName = keyof typeof drawings;

/**
 * Draws one icon at the size given (default 22 px) in the current text colour.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function StaffMenuIcon({
  name,
  size = 22,
  ...svgProps
}: SVGProps<SVGSVGElement> & { name: StaffMenuIconName; size?: number }) {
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
