/**
 * Keeps only the script faces of the Noto story fonts (FONTS-SCRIPTS; Robert, 18 Dec 2026).
 *
 * Why: each Noto package (@fontsource-variable/noto-serif-tc, -thai, -hebrew and the others in
 * src/styles/fonts.css and src/styles/cjk-fonts.css) also ships Latin, Cyrillic, Greek and
 * Vietnamese faces. Literata already draws those letters, so the copies are never needed, but
 * Chrome fetches them anyway: while a Chinese face is still loading it tries every face in
 * --font-story that lists U+FFFD, and every Latin face does. That cost a Chinese chapter about
 * 700 KB of Latin fonts it never drew (measured on PR #932).
 * Who calls it: vite.config.ts, as a PostCSS plugin in css.postcss.plugins, so it runs on every
 * stylesheet after the @imports are inlined.
 * What it calls next: nothing; it removes @font-face rules from the stylesheet it is given.
 */

/** The slice of a PostCSS declaration this plugin reads. */
interface FontFaceDeclaration {
  prop: string;
  value: string;
}

/** The slice of a PostCSS @font-face rule this plugin reads and removes. */
interface FontFaceRule {
  each: (callback: (node: FontFaceDeclaration | { type: string }) => void) => void;
  remove: () => void;
}

/** A PostCSS plugin, as Vite's css.postcss.plugins takes it. */
interface FontFacePlugin {
  postcssPlugin: string;
  AtRule: { 'font-face': (rule: FontFaceRule) => void };
}

/** Story font families whose non-script faces are dropped: the Noto faces behind Literata. */
const notoStoryFamily = /^['"]?Noto (Serif|Naskh) /;

/** The file names of the faces Literata already covers, for example "...-latin-ext-wght-normal.woff2". */
const coveredByLiterata =
  /-(latin|latin-ext|cyrillic|cyrillic-ext|greek|greek-ext|vietnamese)-(wght|\d{3})-normal\b/;

/**
 * Reads one property of a @font-face rule.
 *
 * @param rule - the @font-face rule
 * @param property - for example "font-family" or "src"
 * @returns the value, or '' when the rule has none
 */
function fontFaceValue(rule: FontFaceRule, property: string): string {
  let value = '';
  rule.each((node) => {
    if ('prop' in node && node.prop === property) value = node.value;
  });
  return value;
}

/**
 * Whether a @font-face rule is a Noto story font's copy of letters Literata already has.
 *
 * @param family - the rule's font-family
 * @param source - the rule's src
 * @returns true for a face to drop
 */
export function isRedundantStoryFace(family: string, source: string): boolean {
  return notoStoryFamily.test(family) && coveredByLiterata.test(source);
}

/**
 * The PostCSS plugin that drops those faces.
 *
 * @returns the plugin for Vite's css.postcss.plugins
 */
export function dropRedundantStoryFaces(): FontFacePlugin {
  return {
    postcssPlugin: 'drop-redundant-story-faces',
    AtRule: {
      'font-face': (rule) => {
        // Step 1: read the family and the file; Step 2: drop the face if Literata covers it.
        if (isRedundantStoryFace(fontFaceValue(rule, 'font-family'), fontFaceValue(rule, 'src'))) {
          rule.remove();
        }
      },
    },
  };
}
