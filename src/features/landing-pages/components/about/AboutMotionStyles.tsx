/**
 * AboutMotionStyles: the few moving parts of the About us page (ABOUT-3, board v5.8): the cover
 * wall drifting up and down, and the ring that pulses round today's stop on the journey. Each
 * stops for anyone who asked their system for less motion (WCAG 2.2, 2.3.3), and the wall also
 * stops on hover, on focus and with its Pause button (2.2.2: moving content can be paused).
 *
 * Why a style element here, not in src/styles: only the About page uses it, so it travels in the
 * page's lazy chunk instead of every page's first load. React 19 hoists a <style> with an href and
 * a precedence into the head once, however many sections draw it (inline styles are allowed by
 * the security headers, server/security-headers.ts).
 * Who draws it: CoverWallHero and JourneyBlock. What it calls: nothing.
 */

/** The page's motion rules. */
const motionRules = `
@keyframes about-drift { from { transform: translateY(0); } to { transform: translateY(-50%); } }
.about-wall-track { animation: about-drift 60s linear infinite; }
.about-wall-column:nth-child(2) .about-wall-track { animation-direction: reverse; animation-duration: 70s; }
.about-wall-column:nth-child(3) .about-wall-track { animation-duration: 54s; }
.about-wall:hover .about-wall-track,
.about-wall:focus-within .about-wall-track,
.about-wall[data-paused='true'] .about-wall-track { animation-play-state: paused; }
@keyframes about-pulse { 0% { opacity: 0.8; transform: scale(0.9); } 100% { opacity: 0; transform: scale(1.3); } }
.about-now-ring { animation: about-pulse 2s infinite; }
@media (prefers-reduced-motion: reduce) {
  .about-wall-track, .about-now-ring { animation: none; }
  .about-wall-pause { display: none; }
}
`;

/**
 * Renders the rules once for the whole page.
 *
 * @returns the style element
 */
export function AboutMotionStyles() {
  return (
    <style href="about-motion" precedence="default">
      {motionRules}
    </style>
  );
}
