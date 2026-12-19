/**
 * SocialGlyph: the official one-colour glyph of a social network, for the footer's social row
 * (SOCIAL-FOOT-1, boards J36-FooterSocial and J36-FooterSocial-Night, canvas V158).
 *
 * Why a filled glyph and not a line icon: each network asks that its mark keeps its shape (DoD:
 * third-party logos are never redrawn), and rule 16 asks for line icons in our own interface.
 * The networks' own one-colour marks settle both: the shape is theirs, unchanged, and the colour
 * is ours. See docs/board-fixes.md.
 * How it draws: the mark is an SVG file in public/social/ (Simple Icons, CC0 1.0, 24 x 24), used
 * as a CSS mask over a box filled with the current text colour (white on the footer, day and
 * night). The files load with the footer, so the page's first download carries no path data.
 * Decorative: hidden from screen readers, so the link around it carries the accessible name.
 * Who uses it: FooterSocialLinks. What it calls: nothing (the network names are a type only).
 */
import type { CSSProperties } from 'react';

import type { FooterSocialNetwork } from '@/config/footerSocialProfiles';

/** The networks the footer shows a glyph for (board J36), as the brand config names them. */
export type SocialGlyphNetwork = FooterSocialNetwork;

/**
 * Draws a network's glyph at the size given (default 20 px, board J36), in the current text colour.
 *
 * @param props.network - which network's mark to draw
 * @param props.size - width and height in pixels
 * @returns the glyph
 */
export function SocialGlyph({
  network,
  size = 20,
}: {
  network: SocialGlyphNetwork;
  size?: number;
}) {
  // The mask cuts the mark out of a box painted in currentColor.
  const mask = `url(/social/${network}.svg) center / contain no-repeat`;
  const style: CSSProperties = { width: size, height: size, mask, WebkitMask: mask };
  return <span aria-hidden="true" className="inline-block shrink-0 bg-current" style={style} />;
}
