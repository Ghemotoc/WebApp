/**
 * LandingStyles: the home page's own style rules (S1-E11-85; the drawing Robert approved on
 * 23 Dec 2026). It holds what a class can't say: the headline whose size follows its column, the
 * big quotation mark behind the passage, the hero's larger text, the small editor's boxes and the thread that joins the
 * three steps once they come into view.
 *
 * Why a style element here, not in src/styles: only the home page uses it, so it travels with that
 * page. React 19 hoists a <style> with an href and a precedence into the head once (inline styles
 * are allowed by the security headers, server/security-headers.ts). The same way as
 * AboutMotionStyles.
 * Who draws it: WebsiteHomePage. What it calls: nothing. Colors come only from tokens.css.
 */

/**
 * The rules. The headline takes 188 / its longest line's letters percent of the column, at most
 * 72 px, so three short sentences stay on three lines at every width and in every language; a
 * line too long for its smallest size wraps instead of running out of the page. The thread is
 * drawn already for a visitor who asked for less motion (WCAG 2.2, 2.3.3): data-waiting is only
 * set when motion is allowed (useThreadReveal).
 */
const landingRules = `
.landing-headline { container-type: inline-size; min-width: 0; }
.landing-headline h1 { font-size: clamp(28px, calc(188cqi / var(--headline-letters)), 72px); line-height: 1.08; }
.landing-lead { font-size: 18px; line-height: 28px; }
.landing-passage { font-size: 21px; line-height: 33px; }
.landing-quote-mark { position: absolute; top: -10px; left: 6px; font: 600 220px/1 var(--font-story); color: var(--link); opacity: 0.16; pointer-events: none; user-select: none; }
[data-theme='night'] .landing-quote-mark { opacity: 0.26; }
@media (min-width: 640px) {
  .landing-lead { font-size: 22px; line-height: 34px; }
  .landing-passage { font-size: 26px; line-height: 40px; }
  .landing-quote-mark { top: -14px; left: 12px; font-size: 300px; }
}
.landing-mark { background: var(--card-yellow); color: inherit; }
[data-theme='night'] .landing-mark { background: var(--chip-on); color: var(--chip-on-text); }
.landing-field { background: var(--surface-box); }
[data-theme='night'] .landing-field { background: var(--tint); }
.landing-thread { position: relative; isolation: isolate; }
.landing-thread > li { position: relative; }
.landing-thread > li:not(:last-child)::before, .landing-thread > li:not(:last-child)::after { content: ''; position: absolute; z-index: -1; top: 31px; left: 29px; width: 4px; height: calc(100% + 32px); background: var(--hairline); }
.landing-thread > li:not(:last-child)::after { background: var(--link); transform-origin: left top; }
.landing-thread[data-waiting='true'] > li:not(:last-child)::after { transform: scaleY(0); }
@media (min-width: 1024px) {
  .landing-thread > li:not(:last-child)::before, .landing-thread > li:not(:last-child)::after { top: 29px; left: 50%; width: calc(100% + 32px); height: 4px; }
  .landing-thread[data-waiting='true'] > li:not(:last-child)::after { transform: scaleX(0); }
}
.landing-thread[data-waiting='true'] .landing-step-number { background: var(--surface-box-inner); color: var(--heading); box-shadow: inset 0 0 0 2px var(--chip-on); }
@media (prefers-reduced-motion: no-preference) {
  .landing-thread > li::after { transition: transform 0.8s cubic-bezier(0.4, 0, 0.2, 1); }
  .landing-thread > li:nth-child(2)::after { transition-delay: 0.8s; }
  .landing-step-number { transition: background 0.4s, color 0.4s, box-shadow 0.4s; }
  .landing-thread > li:nth-child(2) .landing-step-number { transition-delay: 0.8s; }
  .landing-thread > li:nth-child(3) .landing-step-number { transition-delay: 1.6s; }
}
`;

/**
 * Renders the rules once for the page.
 *
 * @returns the style element
 */
export function LandingStyles() {
  return (
    <style href="landing-home" precedence="default">
      {landingRules}
    </style>
  );
}
