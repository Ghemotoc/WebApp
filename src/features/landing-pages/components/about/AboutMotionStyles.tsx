/**
 * AboutMotionStyles: the About us page's own style rules (ABOUT-3, board v5.8). Its moving parts:
 * the cover wall drifting up and down, the ring that pulses round today's stop on the journey, a
 * stop's words unfolding in 0.6 s and its dot swelling once as the line reaches it (ABOUT-5b;
 * Robert, 22 Dec 2026, 20:33 UTC: slower and more fluid). Closed words are visibility: hidden, so
 * neither the keyboard nor a screen reader meets them. data-instant (useJourneyGlide) turns the
 * unfolding off while stops above the screen open.
 * Each stops for anyone who asked their system for less motion (WCAG 2.2, 2.3.3), and the wall
 * also stops on hover, on focus and with its Pause button (2.2.2: moving content can be paused).
 * And two look rules. The fade over each value's photo runs from clear to 94% of its brand
 * colour's deep end, so the white words on it read at 5:1 or more (ABOUT-5c; Robert, 22 Dec 2026,
 * 20:41 UTC). And on this page no grey box has an edge (board v5.6; Robert, 19 Dec 2026, 16:33
 * UTC): goal, journey, value and contact cards. Today's stop keeps its raspberry edge and the "?"
 * stop its dashed one, because those are not grey boxes. The rule is scoped to the article that
 * LandingPageView marks data-about-page, so other pages keep their edges after a visit here.
 * The classic authors' card among the live numbers (S1-E5-15) has the box colour by day. At night a
 * box is darker than the tinted cards beside it, so it looked switched off; there it takes their
 * grey (Anna, 28 Dec 2026).
 *
 * Why a style element here, not in src/styles: only the About page uses it, so it travels in the
 * page's lazy chunk instead of every page's first load. React 19 hoists a <style> with an href and
 * a precedence into the head once, however many sections draw it (inline styles are allowed by
 * the security headers, server/security-headers.ts).
 * Who draws it: CoverWallHero, MissionValuesBlock, JourneyBlock and AboutNumbers. What it calls: nothing.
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
.about-fold { display: grid; grid-template-rows: 0fr; visibility: hidden; opacity: 0; transition: grid-template-rows 0.6s cubic-bezier(0.25, 0.1, 0.25, 1), opacity 0.5s ease 0.1s, visibility 0s 0.6s; }
.about-fold[data-open='true'] { grid-template-rows: 1fr; visibility: visible; opacity: 1; transition: grid-template-rows 0.6s cubic-bezier(0.25, 0.1, 0.25, 1), opacity 0.5s ease 0.1s, visibility 0s; }
[data-instant] .about-fold, [data-instant] .about-fold[data-open='true'] { transition: none; }
@keyframes about-arrive { 0% { transform: scale(1); } 40% { transform: scale(1.14); } 100% { transform: scale(1); } }
.about-dot-arrived { animation: about-arrive 0.6s ease; }
.about-value-fade[data-value-fade='raspberry'] { --fade: var(--value-fade-raspberry); --fade-deep: var(--value-fade-raspberry-deep); }
.about-value-fade[data-value-fade='violet'] { --fade: var(--value-fade-violet); --fade-deep: var(--value-fade-violet-deep); }
.about-value-fade[data-value-fade='blue'] { --fade: var(--value-fade-blue); --fade-deep: var(--value-fade-blue-deep); }
.about-value-fade::after { content: ''; position: absolute; inset: 0; background: linear-gradient(to bottom, transparent 0%, color-mix(in srgb, var(--fade) 20%, transparent) 18%, color-mix(in srgb, var(--fade-deep) 80%, transparent) 42%, color-mix(in srgb, var(--fade-deep) 94%, transparent) 100%); }
[data-about-page] .box-surface { border-color: transparent; }
.about-sand-card { background: var(--surface); }
[data-theme='night'] .about-sand-card { background: var(--card-sky); }
@media (prefers-reduced-motion: reduce) {
  .about-wall-track, .about-now-ring, .about-dot-arrived { animation: none; }
  .about-fold, .about-fold[data-open='true'] { transition: none; }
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
