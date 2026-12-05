/**
 * CaretDownIcon: the small filled triangle after a top-bar menu's name (NEWLOOK-2 re-check).
 * Used by: TopBar's visitor menus (Read, Write, Together, Classes). Boards A02 and A10 write the
 * menus as "Read ▾"; the DoD keeps icons as SVG (never a glyph), so the triangle is drawn here at
 * the glyph's size. Decorative: hidden from screen readers, the menu button carries the name.
 */
import type { SVGProps } from 'react';

/**
 * Draws the triangle at the size given (default 10 px) in the current text colour.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function CaretDownIcon({
  size = 10,
  ...svgProps
}: SVGProps<SVGSVGElement> & { size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 10 10"
      fill="currentColor"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      {/* A triangle pointing down, its corners softened like the Inter glyph. */}
      <path d="M1.2 3.2h7.6L5 7.6z" strokeLinejoin="round" />
    </svg>
  );
}
