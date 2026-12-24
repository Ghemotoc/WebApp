/**
 * ThreadStyles: the rules of the red thread that joins three steps (S1-E11-85; a file of its own
 * since S1-E11-92, so it travels with the steps to every page that shows them). It holds what a
 * class can't say: the line between two numbers and how it draws itself.
 *
 * Why a style element: only pages with the steps need it. React 19 hoists a <style> with an href
 * and a precedence into the head once, however many times it is drawn (as LandingStyles does).
 * The thread is drawn already for a visitor who asked for less motion (WCAG 2.2, 2.3.3):
 * data-waiting is only set when motion is allowed (useThreadReveal).
 * Who draws it: ThreadSteps. What it calls: nothing. Colors come only from tokens.css.
 */

/** The rules: down the left side under 1024 px, across from there. */
const threadRules = `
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
export function ThreadStyles() {
  return (
    <style href="landing-thread" precedence="default">
      {threadRules}
    </style>
  );
}
