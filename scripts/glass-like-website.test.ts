/**
 * glass-like-website: began as the guard of the liquid glass GLASS-2 copied from the main
 * website (Robert, 11 Nov 2026); since the new look (NEWLOOK-1a, approved by Robert, 4 Dec 2026)
 * it guards that the glass is gone and the new look's buttons stay as drawn.
 *
 * It reads the two style files as text and checks the rules a later change could quietly drop:
 * the main look's raspberry main button #CA064B with white words and its pressed #9C0239, a hover
 * and press colour in every look, the quiet button white with the control edge, nothing blurred
 * but the mature-content gate's backdrop (MATURE-1; the nav bars lost their frosting in the new
 * look), the coloured bands flat, and the staff area kept flat. Colour contrast itself is tested
 * in token-contrast.test.ts.
 * Who runs it: Vitest (npm test). What it reads: src/styles/tokens.css, src/styles/index.css and
 * every component file under src/ (for a blur of its own).
 */
import { readdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

/** Reads one style file next to this script's folder. */
function readStyles(name: string): string {
  return readFileSync(fileURLToPath(new URL(`../src/styles/${name}`, import.meta.url)), 'utf8');
}

const tokensCss = readStyles('tokens.css');
const indexCss = readStyles('index.css');

/** Every component file under src/ (tests left out), with its text. */
const componentSources = readdirSync(fileURLToPath(new URL('../src', import.meta.url)), {
  recursive: true,
  encoding: 'utf8',
})
  .filter((path) => path.endsWith('.tsx') && !path.endsWith('.test.tsx'))
  .map((path) => ({
    path,
    source: readFileSync(fileURLToPath(new URL(`../src/${path}`, import.meta.url)), 'utf8'),
  }));

/** The text of the first block whose selector list starts with the given text. */
function blockAfter(css: string, selectorStart: string): string {
  const start = css.indexOf(selectorStart);
  if (start === -1) throw new Error(`No block starts with ${selectorStart}`);
  return css.slice(start, css.indexOf('}', start));
}

describe('the main website glass on this app (GLASS-2)', () => {
  it("gives the main look's main button one flat raspberry and pure white words", () => {
    const mainLook = blockAfter(tokensCss, ':root,');
    // The new look (NEWLOOK-1a, Rules › Colours): raspberry #CA064B, pressed #9C0239; it replaces
    // the flat plum #48125D of 20 Nov 2026 (CALM-1).
    expect(mainLook).toContain('--plum-from: #ca064b;');
    expect(mainLook).toContain('--plum-to: #ca064b;');
    expect(mainLook).toContain('--on-plum: #ffffff;');
    expect(mainLook).toContain('--plum-hover-from: #9c0239;');
  });

  it('keeps the raspberry main button at night, pressed #D0245F', () => {
    const nightLook = blockAfter(tokensCss, "[data-theme='night'] {");
    expect(nightLook).toContain('--plum-to: #ca064b;');
    expect(nightLook).toContain('--plum-hover-to: #d0245f;');
  });

  it('writes every text on a dark fill in pure white, day and night', () => {
    // Robert, 27 Nov 2026: a widget with a dark background always has #ffffff text, never cream.
    const mainLook = blockAfter(tokensCss, ':root,');
    for (const token of ['--on-primary', '--chip-on-text', '--band-text', '--on-plum']) {
      expect(mainLook).toContain(`${token}: #ffffff;`);
    }
    expect(tokensCss).toContain('--color-on-featured: #ffffff;');
    expect(tokensCss).toContain('--color-on-featured-soft: #ffffff;');
    // At night a deep band is a dark box, so its text is pure white too.
    const nightBand = blockAfter(indexCss, "[data-theme='night'] :is(.glass-band-deep");
    expect(nightBand).toContain('--on-primary: #ffffff;');
  });

  it('gives every look that sets its own button colours a hover and press colour', () => {
    // Step 1: count the blocks that set the button gradient, then the ones with a hover colour.
    const buttonBlocks = tokensCss.match(/--plum-from: #[0-9a-f]{6};/g) ?? [];
    const hoverBlocks = tokensCss.match(/--plum-hover-from: #[0-9a-f]{6};/g) ?? [];
    expect(hoverBlocks.length).toBe(buttonBlocks.length);
  });

  it('turns the main button to its hover colour on hover, press and the current page', () => {
    expect(indexCss).toContain("&[aria-current='page']");
    // One flat hover colour, no gradient (the flat themes bundle, Robert, 23 Nov 2026).
    const mainButton = blockAfter(indexCss, '@utility button-main');
    expect(mainButton).toContain('background-color: var(--plum-hover-to);');
    expect(mainButton).toContain('background-image: none;');
  });

  it('draws the main button flat and the quiet button white with the control edge', () => {
    // No sheen, rim or coloured shadow on the main button (CALM-2); the quiet button is the white
    // field fill with the 3:1 control edge and Revolver words (NEWLOOK-1a, Rules › Components).
    const mainButton = blockAfter(indexCss, '@utility button-main');
    expect(mainButton).not.toContain('var(--lg-dark-sheen)');
    expect(mainButton).toContain('box-shadow: none;');
    const quietButton = blockAfter(indexCss, '@utility button-glass');
    expect(quietButton).toContain('background-color: var(--field);');
    expect(quietButton).toContain('border: 1px solid var(--control-border);');
    expect(quietButton).toContain('box-shadow: none;');
  });

  it('draws the floating bars as one flat colour, the matte lilac top bar by day', () => {
    const floatingBar = blockAfter(indexCss, '@utility glass-float');
    // The main look by day paints the lilac bar through --nav-bar-bg (NEWLOOK-1a); every other
    // look keeps --lg-float-bg. The blur reads --nav-blur, which is none in every member set.
    expect(floatingBar).toContain('background-image: var(--nav-bar-bg, var(--lg-float-bg));');
    expect(floatingBar).toContain('backdrop-filter: var(--nav-blur);');
    expect(tokensCss).toContain('--nav-bar-bg: linear-gradient(#f6f1fb, #f6f1fb);');
  });

  it('blurs nothing but the mature-content gate: the nav bars lost their frosting', () => {
    // Every blur in the style sheet is none or the nav blur, and the nav blur is none.
    const blurs = [...indexCss.matchAll(/(?<!-)backdrop-filter:\s*([^;]+);/g)].map(
      (match) => match[1],
    );
    // One exception: the mature-content gate frosts the page behind its box (MATURE-1, boards
    // B23 and B23b, approved by Robert, 16 Dec 2026, 18:15 UTC), and only that backdrop.
    const gateBackdrop = blockAfter(indexCss, '.tmc-mature-gate::backdrop {');
    expect(gateBackdrop).toContain('backdrop-filter: blur(18px);');
    const gateBlurs = indexCss.match(/(?<!-)backdrop-filter: blur\(18px\);/g) ?? [];
    expect(gateBlurs).toHaveLength(1);
    const otherBlurs = blurs.filter((value) => value !== 'none' && value !== 'var(--nav-blur)');
    expect(otherBlurs).toEqual(['blur(18px)']);
    const dayBlock = blockAfter(tokensCss, "[data-theme='light'] {");
    expect(dayBlock).toContain('--lg-blur: none;');
    expect(dayBlock).toContain('--nav-blur: none;');
    const nightBlock = blockAfter(tokensCss, "[data-theme='night'] {");
    expect(nightBlock).toContain('--nav-blur: none;');
    // No component asks for a blur of its own.
    expect(componentSources.filter(({ source }) => /backdrop-blur-\[/.test(source))).toEqual([]);
  });

  it('draws the coloured bands flat', () => {
    expect(indexCss).toContain('.glass-band-deep');
    expect(indexCss).toContain('.glass-band-tint');
  });

  it('draws the logo and wordmark in Revolver in the main look (LOGO-2)', () => {
    const mainLook = blockAfter(tokensCss, ':root,');
    expect(mainLook).toContain('--logo: #2a0e33;');
  });

  it('keeps the staff area flat: no blur on its bars', () => {
    const staffBar = blockAfter(indexCss, "[data-area='staff'] .glass-float");
    expect(staffBar).toContain('backdrop-filter: none;');
    expect(staffBar).toContain('background-image: none;');
  });
});
