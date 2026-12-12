/**
 * InfoIcon: the lower-case "i" inside every i button, drawn as an inline SVG (DESIGN canvas
 * Version 80; Robert, 12 Dec 2026, 09:57 UTC: the live "i" showed as a capital "I", off-centre).
 * A font glyph sits on the font's baseline and picks up the text-transform of whatever it is in
 * (a kicker, a pill), so it never centred the same way twice; a drawn dot and stem centre exactly
 * in every font, look and theme.
 * Used by: InfoTooltip (the field, fact and small i buttons). Decorative: hidden from screen
 * readers, so the button around it keeps its own accessible name (aria-label).
 */
import type { SVGProps } from 'react';

/**
 * Draws the "i" at the size given (default 16 px) in the current text colour.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function InfoIcon({ size = 16, ...svgProps }: SVGProps<SVGSVGElement> & { size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 16 16"
      fill="currentColor"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      {/* The dot, then the stem with rounded ends (canvas V80, kit ag.css .hjtip). */}
      <circle cx="8" cy="4.25" r="1.25" />
      <rect x="7" y="6.5" width="2" height="6.25" rx="1" />
    </svg>
  );
}
