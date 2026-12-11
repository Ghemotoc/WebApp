/**
 * The CI contrast test (story S1-E1-03 acceptance criterion: "Given any text and background token
 * pair, when the contrast test runs in CI, then it meets WCAG 2.2 AA"), in light and night mode.
 *
 * It reads the real values from src/styles/tokens.css, so the test and the app can never disagree.
 * It lives in scripts/ because it reads a file from disk, which runs in plain Node.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import { contrastRatio } from '../src/lib/contrast';
import { yearRoundLooks } from '../src/lib/looks';
import { contrastPairs } from '../src/styles/contrast-pairs';

const tokensCss = readFileSync(
  fileURLToPath(new URL('../src/styles/tokens.css', import.meta.url)),
  'utf8',
);

/**
 * Reads the colour tokens from one block of tokens.css: plain colours ("--name: #hex;") and plain
 * references to one other token ("--name: var(--other);", such as "--thread: var(--accent);").
 *
 * @param selector - the block's selector exactly as written, for example [data-theme='night']
 * @returns token name → hex colour, or the text "var(--other)" for a reference, which
 *   resolveReferences answers once the blocks are laid over each other (colours with
 *   transparency, such as the glass, are skipped: the test measures the solid look-alikes, such
 *   as --surface)
 * Errors: throws when tokens.css has no block with that selector.
 */
function readTokenBlock(selector: string): Map<string, string> {
  const escapedSelector = selector.replace(/[[\]]/g, '\\$&');
  const blockOpening = new RegExp(`(^|\\n)${escapedSelector}\\s*\\{`);
  const startIndex = tokensCss.search(blockOpening);
  if (startIndex === -1) throw new Error(`tokens.css has no ${selector} block.`);
  const block = tokensCss.slice(startIndex, tokensCss.indexOf('\n}', startIndex));
  const tokens = new Map<string, string>();

  // Each value is either a hex colour or a reference to one other token.
  const declaration = /--([a-z0-9-]+):\s*(#[0-9a-f]{6}|var\(--[a-z0-9-]+\))\s*;/gi;
  for (const match of block.matchAll(declaration)) {
    if (match[1] !== undefined && match[2] !== undefined) tokens.set(match[1], match[2]);
  }
  return tokens;
}

/**
 * Lays one set of tokens over another, as the cascade does for blocks that apply to one element.
 *
 * @param layers - token sets from the first block to the last
 * @returns the tokens the element ends up with, references not yet answered
 */
function layered(...layers: Map<string, string>[]): Map<string, string> {
  return new Map(layers.flatMap((layer) => [...layer]));
}

/**
 * Follows one token's references to the colour at the end of the chain, for example
 * --thread → --accent → --accent-deep in high contrast.
 *
 * @param tokens - one element's tokens, references included
 * @param name - the token to follow
 * @param visited - the tokens already passed, so a loop ends instead of running for ever
 * @returns the colour, or undefined when the chain ends at a missing token or loops
 */
function followReference(
  tokens: Map<string, string>,
  name: string,
  visited: Set<string>,
): string | undefined {
  const value = tokens.get(name);
  if (value === undefined || visited.has(name)) return undefined;
  const referencedName = /^var\(--([a-z0-9-]+)\)$/i.exec(value)?.[1];
  // A plain colour ends the chain.
  if (referencedName === undefined) return value;
  visited.add(name);
  return followReference(tokens, referencedName, visited);
}

/**
 * Answers every reference in one element's tokens, the way a browser does: "var(--accent)" takes
 * the value --accent has on the same element.
 *
 * @param tokens - one element's tokens, references included
 * @returns the same tokens as colours only; a reference that leads nowhere is left out, so the
 *   pair that needs it reports "token missing"
 */
function resolveReferences(tokens: Map<string, string>): Map<string, string> {
  const resolved = new Map<string, string>();
  for (const name of tokens.keys()) {
    const colour = followReference(tokens, name, new Set());
    if (colour !== undefined) resolved.set(name, colour);
  }
  return resolved;
}

/**
 * The colours of an element inside another, such as the staff area inside the page. The outer
 * element's references are answered there first and reach the inner element as finished colours
 * (so --thread on <html> stays the member accent); then the inner element's own blocks lie over
 * them, and their references are answered with the inner element's colours.
 *
 * @param outer - the outer element's tokens, references included
 * @param innerLayers - the inner element's blocks, from the first in tokens.css to the last
 * @returns the inner element's colours
 */
function inside(
  outer: Map<string, string>,
  ...innerLayers: Map<string, string>[]
): Map<string, string> {
  return resolveReferences(layered(resolveReferences(outer), ...innerLayers));
}

const lightTokens = readTokenBlock("[data-theme='light']");
const nightTokens = readTokenBlock("[data-theme='night']");
const staffLightTokens = readTokenBlock("[data-area='staff']");
const staffNightTokens = readTokenBlock("[data-theme='night'] [data-area='staff']");

/**
 * The four looks to check: members by day and at night, and the staff area by day and at night
 * (the staff area sits inside the page, so its values lie over the member ones).
 */
const themes = {
  light: resolveReferences(lightTokens),
  night: resolveReferences(nightTokens),
  staffLight: inside(lightTokens, staffLightTokens),
  staffNight: inside(nightTokens, staffLightTokens, staffNightTokens),
};

/**
 * Lists the pairs in one theme that fall below their minimum ratio.
 *
 * @param tokens - the theme's token values
 * @returns one line per failing pair (empty when all pass)
 */
function failingPairs(tokens: Map<string, string>): string[] {
  return contrastPairs.flatMap((pair) => {
    const foreground = tokens.get(pair.foreground);
    const background = tokens.get(pair.background);
    if (foreground === undefined || background === undefined) {
      return [`${pair.foreground} on ${pair.background}: token missing`];
    }
    const ratio = contrastRatio(foreground, background);
    return ratio < pair.minimumRatio
      ? [`${pair.foreground} on ${pair.background} (${pair.usedFor}): ${ratio.toFixed(2)}`]
      : [];
  });
}

/**
 * The looks a member can see by day (bundle G2 THEMES): each look block laid over the day tokens.
 * Lilac mist is the day set itself. Each block is read through its swatch selector, which starts
 * a line in tokens.css ("[data-look-swatch='sorbet'] {").
 */
const lookTokens = new Map(
  [...yearRoundLooks]
    .filter((look) => look !== 'lilac')
    .map((look) => [look, readTokenBlock(`[data-look-swatch='${look}']`)] as const),
);

/**
 * Reads one high contrast block (bundle CONTRAST-1) over the theme and look it lies on. The block
 * sits on the same element (<html>), so its references are answered together with theirs: that
 * is how each look's own deep accent reaches buttons, links, the focus ring and the thread
 * (--thread → --accent → --accent-deep).
 *
 * @param selector - the block's last selector line, exactly as written
 * @param under - the tokens the block lies over (the look by day, or the night set), references
 *   included
 * @returns the colours an element ends up with in high contrast
 */
function highContrastTokens(selector: string, under: Map<string, string>): Map<string, string> {
  return resolveReferences(layered(under, readTokenBlock(selector)));
}

const highContrastLight = "[data-contrast='more'][data-theme='light']";
const highContrastNight = "[data-contrast='more'][data-theme='night']";

/**
 * The lines high contrast must reach: text 7:1 (WCAG 2.2, 1.4.6 Contrast (Enhanced)) where the
 * normal themes reach 4.5:1, and edges 4.5:1 where they reach 3:1 (bundle CONTRAST-1).
 *
 * @param tokens - one high contrast set
 * @returns one line per failing pair (empty when all pass)
 */
function failingHighContrastPairs(tokens: Map<string, string>): string[] {
  return contrastPairs.flatMap((pair) => {
    const foreground = tokens.get(pair.foreground);
    const background = tokens.get(pair.background);
    if (foreground === undefined || background === undefined) {
      return [`${pair.foreground} on ${pair.background}: token missing`];
    }
    const minimumRatio = pair.minimumRatio === 4.5 ? 7 : 4.5;
    const ratio = contrastRatio(foreground, background);
    return ratio < minimumRatio
      ? [`${pair.foreground} on ${pair.background} (${pair.usedFor}): ${ratio.toFixed(2)}`]
      : [];
  });
}

describe('design token contrast', () => {
  it('every token pair meets WCAG 2.2 AA in light mode', () => {
    expect(failingPairs(themes.light)).toEqual([]);
  });

  it('every token pair meets WCAG 2.2 AA in night mode, with the same rules', () => {
    expect(failingPairs(themes.night)).toEqual([]);
  });

  it('every token pair meets WCAG 2.2 AA in the staff area, by day and at night', () => {
    expect(failingPairs(themes.staffLight)).toEqual([]);
    expect(failingPairs(themes.staffNight)).toEqual([]);
  });

  it('uses the new look colours by day: white page, Isabelline boxes, Revolver headings (NEWLOOK-1a)', () => {
    // Rules › Colours of the handover doc (approved by Robert, 4 Dec 2026, 19:39 UTC).
    expect(themes.light.get('paper')).toBe('#ffffff');
    expect(themes.light.get('surface-box')).toBe('#f4f0ec');
    expect(themes.light.get('line-box')).toBe('#e4dcd3');
    expect(themes.light.get('border')).toBe('#e4dcd3');
    expect(themes.light.get('ink')).toBe('#33283a');
    expect(themes.light.get('heading')).toBe('#2a0e33');
    expect(themes.light.get('body')).toBe('#5f5266');
    expect(themes.light.get('link')).toBe('#ba1650');
    expect(themes.light.get('control-border')).toBe('#6f5a78');
    expect(themes.light.get('focus-ring')).toBe('#2a0e33');
    expect(themes.light.get('nav-glass')).toBe('#f6f2fa');
    expect(themes.light.get('story-ink')).toBe('#2a0e33');
  });

  it('takes the new look muted text, edges and pressed quiet button at night (NEWLOOK-1a)', () => {
    expect(themes.night.get('body')).toBe('#a1a1aa');
    expect(themes.night.get('control-border')).toBe('#6b6b75');
    expect(themes.night.get('pill-gold-text')).toBe('#fff4e4');
    // A selected control is the one violet at night; Revolver with white words by day.
    expect(themes.night.get('quiet-pressed-bg')).toBe('#7b3a91');
    expect(themes.night.get('quiet-pressed-text')).toBe('#ffffff');
    expect(themes.night.get('chip-on')).toBe('#7b3a91');
    expect(themes.light.get('quiet-pressed-bg')).toBe('#2a0e33');
    expect(themes.light.get('chip-on')).toBe('#2a0e33');
    // The staff area takes the same muted text since NEWLOOK-14.
    expect(themes.staffLight.get('body')).toBe('#5f5266');
    expect(themes.staffNight.get('quiet-pressed-bg')).toBe('#7b3a91');
  });

  it('draws eyebrows in the heading colour by day and white at night, never gold (one colour set for text, Robert, 23 Nov 2026)', () => {
    expect(themes.light.get('eyebrow')).toBe('#2a0e33');
    expect(themes.night.get('eyebrow')).toBe('#ffffff');
  });

  it('turns the interface black, white and grey at night, with the raspberry main button (NEWLOOK-1a)', () => {
    expect(themes.night.get('paper')).toBe('#0e0e10');
    expect(themes.night.get('ink')).toBe('#ffffff');
    expect(themes.night.get('heading')).toBe('#ffffff');
    expect(themes.night.get('plum-to')).toBe('#ba1650');
    expect(themes.night.get('link')).toBe('#ff6b9a');
    expect(themes.night.get('story-ink')).toBe('#ece7ef');
    // No cobalt is left on the main action (the sky genre band keeps its own deep blue).
    expect(themes.night.get('plum-hover-to')).not.toBe('#1a5bc4');
  });

  it('draws night as one flat page with solid grey boxes and a #141416 top bar (NIGHT-2; NEWLOOK-1a)', () => {
    // Page < bar and field < box < card inside a box, all solid: no see-through glass.
    expect(themes.night.get('surface')).toBe('#18181b');
    expect(themes.night.get('surface-box')).toBe('#18181b');
    expect(themes.night.get('surface-box-inner')).toBe('#232327');
    expect(themes.night.get('surface-glass')).toBe('#18181b');
    expect(themes.night.get('nav-glass')).toBe('#141416');
    expect(themes.night.get('field')).toBe('#141416');
    expect(themes.night.get('line-box')).toBe('#2a2a2f');
    expect(themes.night.get('story-paper')).toBe('#141416');
    // White text reads at 7:1 or more on a box; meta text reaches AA (4.5:1).
    const box = themes.night.get('surface') ?? '';
    expect(contrastRatio(themes.night.get('ink') ?? '', box)).toBeGreaterThanOrEqual(7);
    expect(contrastRatio(themes.night.get('body') ?? '', box)).toBeGreaterThanOrEqual(4.5);
  });

  it('draws the main button in one flat raspberry, day and night (NEWLOOK-1a)', () => {
    // Rules › Colours: raspberry #BA1650, pressed #8F0F3D by day and #D0245F at night; it
    // replaces the plum #48125D by day and Valentino #7B3A91 at night (CALM-1; 23 Nov 2026).
    expect(themes.light.get('plum-from')).toBe('#ba1650');
    expect(themes.light.get('plum-to')).toBe('#ba1650');
    expect(themes.light.get('plum-hover-from')).toBe('#8f0f3d');
    expect(themes.light.get('plum-hover-to')).toBe('#8f0f3d');
    expect(themes.night.get('plum-from')).toBe('#ba1650');
    expect(themes.night.get('plum-to')).toBe('#ba1650');
    expect(themes.night.get('plum-hover-from')).toBe('#d0245f');
    expect(themes.night.get('plum-hover-to')).toBe('#d0245f');
    // White labels on the button and its pressed colours (WCAG 2.2, 1.4.3).
    for (const fill of ['#ba1650', '#8f0f3d', '#d0245f']) {
      expect(contrastRatio('#ffffff', fill)).toBeGreaterThanOrEqual(4.5);
    }
  });

  it('draws staff at night in the new look night, with amber kept for warnings (NEWLOOK-14, boards S01 to S11)', () => {
    const staffNight = themes.staffNight;
    // The #0E0E10 page, #141416 bar and menu, #18181B boxes and the raspberry main button.
    expect(staffNight.get('paper')).toBe('#0e0e10');
    expect(staffNight.get('surface')).toBe('#18181b');
    expect(staffNight.get('nav-glass')).toBe('#141416');
    expect(staffNight.get('plum-to')).toBe('#ba1650');
    expect(staffNight.get('on-plum')).toBe('#ffffff');
    // Violet marks the open page and a selected control; the Staff strip takes it too.
    expect(staffNight.get('staff-strip')).toBe('#7b3a91');
    // Amber #FFC98A on #2A2118 is the warning and the destructive colour (staff canvas).
    expect(staffNight.get('staff-warn')).toBe('#ffc98a');
    expect(staffNight.get('staff-warn-bg')).toBe('#2a2118');
    expect(staffNight.get('destructive')).toBe('#ffc98a');
    expect(contrastRatio('#ffc98a', '#2a2118')).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio('#ffc98a', staffNight.get('paper') ?? '')).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio('#ffc98a', staffNight.get('surface') ?? '')).toBeGreaterThanOrEqual(4.5);
  });

  it("draws the thread in each look's own accent by day and white at night (CALM-1; NEWLOOK-1a)", () => {
    expect(themes.light.get('thread')).toBe('#ba1650');
    expect(themes.night.get('thread')).toBe('#ffffff');
    expect(themes.staffLight.get('thread')).toBe(themes.staffLight.get('accent'));
    for (const [look, tokens] of lookTokens) {
      const day = resolveReferences(layered(lightTokens, tokens));
      expect({ look, thread: day.get('thread') }).toEqual({ look, thread: day.get('accent') });
    }
  });

  it('draws every page as one flat colour, with no mesh or blobs in any theme (Robert, 23 Nov 2026)', () => {
    // The mesh and blob tokens are gone, so nothing can paint a gradient behind the page.
    expect(tokensCss).not.toMatch(/--(mesh|blob)-/);
    expect(tokensCss).not.toContain('--night-sky');
    // Every band's two ends are the same colour, by day, at night and in high contrast.
    for (const tokens of [themes.light, themes.night]) {
      for (const tone of ['plum', 'sage', 'gold', 'sky', 'neutral', 'blush']) {
        expect({ tone, to: tokens.get(`band-${tone}-to`) }).toEqual({
          tone,
          to: tokens.get(`band-${tone}-from`),
        });
      }
    }
  });

  it('keeps text, headings, meta lines and links readable on every theme page (flat themes)', () => {
    const looksByDay = new Map([
      ['lilac', themes.light],
      ...[...lookTokens].map(
        ([look, tokens]) => [look, resolveReferences(layered(lightTokens, tokens))] as const,
      ),
    ]);
    const failing = [...looksByDay].flatMap(([look, day]) =>
      ['ink', 'heading', 'body', 'meta', 'link', 'accent']
        .map((text) => ({
          text,
          ratio: contrastRatio(day.get(text) ?? '', day.get('paper') ?? ''),
        }))
        .filter(({ ratio }) => ratio < 4.5)
        .map(({ text, ratio }) => `${look}: ${text} on its page ${ratio.toFixed(2)}`),
    );
    expect(failing).toEqual([]);
  });

  it('keeps each theme colour at night, with white labels and accent text that read (Robert, 23 Nov 2026)', () => {
    for (const look of yearRoundLooks.filter((name) => name !== 'lilac')) {
      const night = resolveReferences(
        layered(nightTokens, readTokenBlock(`[data-theme='night'][data-look='${look}']`)),
      );
      const day = resolveReferences(layered(lightTokens, lookTokens.get(look) ?? new Map()));
      // The button is the theme's own colour, the same as by day.
      expect({ look, button: night.get('plum-to') }).toEqual({ look, button: day.get('plum-to') });
      // Its white label reads on the button and on its hover; the accent reads on the night box.
      const box = night.get('surface-box') ?? '';
      const readable = {
        label: contrastRatio('#ffffff', night.get('plum-to') ?? '') >= 4.5,
        hoverLabel: contrastRatio('#ffffff', night.get('plum-hover-to') ?? '') >= 4.5,
        accent: contrastRatio(night.get('accent') ?? '', box) >= 4.5,
        logo: contrastRatio(night.get('logo') ?? '', night.get('paper') ?? '') >= 4.5,
      };
      expect({ look, readable }).toEqual({
        look,
        readable: { label: true, hoverLabel: true, accent: true, logo: true },
      });
      expect({ look, failing: failingPairs(night) }).toEqual({ look, failing: [] });
    }
  });

  it('draws the staff area by day in the new look, with the Revolver Staff strip (NEWLOOK-14)', () => {
    // Boards S01 to S11: the member colours, with the matte lilac bar and side menu.
    expect(themes.staffLight.get('paper')).toBe('#ffffff');
    expect(themes.staffLight.get('surface-box')).toBe('#f4f0ec');
    expect(themes.staffLight.get('line-box')).toBe('#e4dcd3');
    expect(themes.staffLight.get('plum-to')).toBe('#ba1650');
    expect(themes.staffLight.get('nav-glass')).toBe('#f6f2fa');
    expect(themes.staffLight.get('staff-strip')).toBe('#2a0e33');
    expect(themes.staffLight.get('staff-pick')).toBe('#f6f2fa');
    // The warning red on its pale fill and on the page (an open removal order, a near deadline).
    for (const background of ['#fbeaec', '#ffffff', '#f6f2fa', '#f4f0ec']) {
      expect(
        contrastRatio(themes.staffLight.get('staff-warn') ?? '', background),
      ).toBeGreaterThanOrEqual(4.5);
    }
  });

  it('keeps the old staff plum out of the staff area', () => {
    for (const colours of [themes.staffLight, themes.staffNight]) {
      for (const token of ['plum-to', 'primary', 'chip-on', 'staff-strip', 'focus-ring', 'link']) {
        expect({ token, value: colours.get(token) }).not.toEqual({ token, value: '#48125d' });
      }
    }
  });

  it('never uses gold as small text on light backgrounds (it reaches only about 1.6:1 on paper)', () => {
    const textTokensOnLight = contrastPairs
      .filter((pair) => pair.minimumRatio === 4.5)
      .map((pair) => themes.light.get(pair.foreground));

    expect(textTokensOnLight).not.toContain(themes.light.get('gold'));
  });

  it('defines the same tokens in both themes', () => {
    // The night block also keeps --surface-box-solid, the box's solid look-alike from CALM-1c.
    // Since the new look (NEWLOOK-1a) the day field, rim and bar are solid too; only the day rim
    // of the old glass (--lg-rim) stays see-through, and the segmented track is solid by day only.
    // --cover-ink is night only: by day an Ink cover draws its own colour (NEWLOOK-1b, board Q01n).
    const solidOnlyAtNight = new Set(['lg-rim', 'cover-ink']);
    const solidOnlyByDay = new Set(['track']);
    const nightKeys = [...themes.night.keys()].filter((name) => !solidOnlyAtNight.has(name));
    const lightKeys = [...themes.light.keys(), 'surface-box-solid'].filter(
      (name) => !solidOnlyByDay.has(name),
    );
    expect(nightKeys.sort()).toEqual(lightKeys.sort());
  });

  it('keeps muted text and links readable on the box surface by day (CALM-1c)', () => {
    const box = themes.light.get('surface-box') ?? '';
    expect(contrastRatio(themes.light.get('body') ?? '', box)).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio(themes.light.get('link') ?? '', box)).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio(themes.light.get('heading') ?? '', box)).toBeGreaterThanOrEqual(7);
  });

  it('keeps muted text readable on the night box surface (CALM-1c)', () => {
    const box = themes.night.get('surface-box-solid') ?? '';
    expect(contrastRatio(themes.night.get('body') ?? '', box)).toBeGreaterThanOrEqual(4.5);
  });

  it('every look meets WCAG 2.2 AA by day (bundle G2 THEMES)', () => {
    for (const [look, tokens] of lookTokens) {
      // The look's block lies on <html> with the day block, so references are answered after.
      const day = resolveReferences(layered(lightTokens, tokens));
      expect({ look, failing: failingPairs(day) }).toEqual({
        look,
        failing: [],
      });
    }
  });

  it('keeps white readable on every accent and every accent readable on its page', () => {
    for (const [look, tokens] of lookTokens) {
      const day = resolveReferences(layered(lightTokens, tokens));
      const accent = day.get('accent') ?? '';
      expect({ look, onAccent: contrastRatio('#ffffff', accent) >= 4.5 }).toEqual({
        look,
        onAccent: true,
      });
      expect({ look, onPaper: contrastRatio(accent, day.get('paper') ?? '') >= 4.5 }).toEqual({
        look,
        onPaper: true,
      });
    }
  });

  it('keeps the staff area plain whatever look a member picked', () => {
    // Every token a look changes is set again by the staff block, so no look reaches staff pages.
    for (const tokens of lookTokens.values()) {
      const leaking = [...tokens.keys()].filter((name) => !staffLightTokens.has(name));
      expect(leaking).toEqual([]);
    }
  });
  it('reaches 7:1 for text and 4.5:1 for edges in high contrast, with every look (CONTRAST-1)', () => {
    const looksByDay = new Map([
      ['lilac', lightTokens],
      ...[...lookTokens].map(([look, tokens]) => [look, layered(lightTokens, tokens)] as const),
    ]);
    for (const [look, day] of looksByDay) {
      const tokens = highContrastTokens(highContrastLight, day);
      expect({ look, failing: failingHighContrastPairs(tokens) }).toEqual({ look, failing: [] });
    }
  });

  it('reaches the same lines in high contrast at night (CONTRAST-1)', () => {
    const tokens = highContrastTokens(highContrastNight, nightTokens);
    expect(failingHighContrastPairs(tokens)).toEqual([]);
  });

  it('draws high contrast on plain white by day and plain black at night (Robert, 13 Nov 2026)', () => {
    const day = highContrastTokens(highContrastLight, lightTokens);
    const night = highContrastTokens(highContrastNight, nightTokens);
    for (const surface of ['paper', 'surface', 'story-paper']) {
      expect({ surface, colour: day.get(surface) }).toEqual({ surface, colour: '#ffffff' });
      expect({ surface, colour: night.get(surface) }).toEqual({ surface, colour: '#000000' });
    }
  });

  it('keeps each theme in high contrast as its own deep accent', () => {
    for (const [look, tokens] of lookTokens) {
      const day = layered(lightTokens, tokens);
      const highContrast = highContrastTokens(highContrastLight, day);
      const deepAccent = day.get('accent-deep');
      for (const name of ['primary', 'link', 'chip-on', 'plum-from', 'focus-ring', 'logo']) {
        expect({ look, name, colour: highContrast.get(name) }).toEqual({
          look,
          name,
          colour: deepAccent,
        });
      }
    }
    // No two themes share a deep accent, so the theme still shows.
    const deepAccents = [...lookTokens.values()].map((tokens) => tokens.get('accent-deep'));
    expect(new Set(deepAccents).size).toBe(deepAccents.length);
  });

  it('gives high contrast the same tokens by day and at night', () => {
    // By day the accent tokens are references to the look's deep accent, so they are not plain
    // colours there; everything the day block sets as a colour, night sets too.
    const dayColourNames = [...readTokenBlock(highContrastLight)]
      .filter(([, value]) => value.startsWith('#'))
      .map(([name]) => name);
    const nightNames = new Set(readTokenBlock(highContrastNight).keys());
    expect(dayColourNames.filter((name) => !nightNames.has(name))).toEqual([]);
  });

  it('reaches the high contrast lines in the staff area too, with no purple', () => {
    // The staff blocks declare a few references of their own (--thread: var(--accent)), which the
    // browser works out on the staff root, so they are answered after the staff layer (S1-E11-40).
    const staffDay = resolveReferences(
      layered(
        highContrastTokens(highContrastLight, layered(lightTokens, staffLightTokens)),
        readTokenBlock("[data-contrast='more'] [data-area='staff']"),
      ),
    );
    const staffNight = resolveReferences(
      layered(
        highContrastTokens(
          highContrastNight,
          layered(nightTokens, staffLightTokens, staffNightTokens),
        ),
        readTokenBlock("[data-contrast='more'] [data-area='staff']"),
        readTokenBlock("[data-contrast='more'][data-theme='night'] [data-area='staff']"),
      ),
    );
    expect(failingHighContrastPairs(staffDay)).toEqual([]);
    expect(failingHighContrastPairs(staffNight)).toEqual([]);
    expect([...staffDay.values()]).not.toContain('#2a0e33');
  });
});
