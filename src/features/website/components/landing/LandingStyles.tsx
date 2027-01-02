/**
 * LandingStyles: the home page's own style rules (S1-E11-85; the drawing Robert approved on
 * 23 Dec 2026). It holds what a class can't say: the headline whose size follows its column, the
 * big quotation mark behind the passage, the hero's larger text and the small editor's boxes. The
 * thread that joins the three steps has its own file, ThreadStyles (S1-E11-92).
 *
 * Why a style element here, not in src/styles: only the home page's parts need it, so it travels
 * with them. React 19 hoists a <style> with an href and a precedence into the head once (inline styles
 * are allowed by the security headers, server/security-headers.ts). The same way as
 * AboutMotionStyles.
 * Who draws it: WebsiteHomePage, and GuessPreview for the paper card (S1-E11-114).
 * What it calls: nothing. Colors come only from tokens.css.
 */

/**
 * The rules. The headline takes 178 / its longest line's letters percent of the column, at most
 * 72 px, so three short sentences stay on three lines at every width and in every language; a
 * line too long for its smallest size wraps instead of running out of the page. The widest line
 * of the ten languages is German's italic one, 0.535 of the size a letter, so 178 leaves 5% free
 * (S1-E20-29; 188 and at least 28 px before the italics broke two lines on a 320 px phone).
 * The quotation mark is the one each language uses. The German one („) sits on the line and the
 * French, Norwegian and Danish ones («, ») in the middle of it, so they move up to where the
 * English one is and stay clear of the words (S1-E18-22).
 */
const landingRules = `
.landing-headline { container-type: inline-size; min-width: 0; }
.landing-headline h1 { font-size: clamp(22px, calc(178cqi / var(--headline-letters)), 72px); }
.landing-lead { font-size: 18px; line-height: 28px; }
.landing-passage { font-size: 21px; line-height: 33px; }
.landing-quote-mark { position: absolute; top: -10px; left: 6px; font: 600 220px/1 var(--font-story); color: var(--link); opacity: 0.16; pointer-events: none; user-select: none; }
[data-theme='night'] .landing-quote-mark { opacity: 0.26; }
.landing-quote-mark:lang(de) { translate: 0 -0.66em; }
.landing-quote-mark:is(:lang(fr), :lang(nb), :lang(da)) { translate: 0 -0.3em; }
@media (min-width: 640px) {
  .landing-lead { font-size: 22px; line-height: 34px; }
  .landing-passage { font-size: 26px; line-height: 40px; }
  .landing-quote-mark { top: -14px; left: 12px; font-size: 300px; }
}
.landing-mark { background: var(--card-yellow); color: inherit; }
[data-theme='night'] .landing-mark { background: var(--chip-on); color: var(--chip-on-text); }
.landing-field { background: var(--surface-box); }
[data-theme='night'] .landing-field { background: var(--tint); }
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
