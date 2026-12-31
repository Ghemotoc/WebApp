/**
 * Measures the relationship map's own colors (the --cast-* tokens, story S1-E17-39) by day and at
 * night: names and letters 4.5:1, the resting line 3:1 (WCAG 2.2, 1.4.3 and 1.4.11).
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { contrastRatio, hexToRgb } from '@/lib/contrast';

const css = readFileSync('src/styles/tokens.css', 'utf8');

/** The tokens of the block that starts with this selector. */
function tokensOf(selector: string): Record<string, string> {
  const start = css.indexOf(`\n${selector},`);
  const block = css.slice(start, css.indexOf('\n}', start));
  return Object.fromEntries(
    [...block.matchAll(/--cast-([\w-]+):\s*(#\w+);/g)].map((match) => [match[1], match[2]]),
  );
}

const day = tokensOf('.cast-map');
// Night starts from the day's values and takes its own where it has one.
const night = { ...day, ...tokensOf("[data-theme='night'] .cast-map") };

describe.each([
  ['day', day],
  ['night', night],
])('the relationship map by %s', (_, colors) => {
  /** How far two of the map's colors stand apart. */
  const ratio = (one: string, other: string) =>
    contrastRatio(colors[one] ?? '', colors[other] ?? '');

  it('keeps faded names readable and resting lines visible', () => {
    expect(ratio('faded-name', 'ground')).toBeGreaterThanOrEqual(4.5);
    expect(ratio('line', 'ground')).toBeGreaterThanOrEqual(3);
  });

  /** 30% of a face's color over the map's own, as the stylesheet mixes a faded face. */
  const fadedFace = (face: string) => {
    const [front, back] = [hexToRgb(colors[face] ?? ''), hexToRgb(colors.ground ?? '')];
    const mixed = front.map((part, index) => Math.round(part * 0.3 + (back[index] ?? 0) * 0.7));
    return `#${mixed.map((part) => part.toString(16).padStart(2, '0')).join('')}`;
  };

  it('keeps the letters readable on every faded face', () => {
    const onPlain = contrastRatio(colors['faded-name'] ?? '', fadedFace('plain-face'));
    expect(onPlain).toBeGreaterThanOrEqual(4.5);
    for (const family of [0, 1, 2, 3, 4]) {
      const face = fadedFace(`family-${String(family)}`);
      expect(contrastRatio(colors['faded-letters'] ?? '', face)).toBeGreaterThanOrEqual(4.5);
    }
  });

  it('keeps the letters readable on every face', () => {
    expect(ratio('plain-letters', 'plain-face')).toBeGreaterThanOrEqual(4.5);
    for (const family of [0, 1, 2, 3, 4]) {
      expect(ratio('letters', `family-${String(family)}`)).toBeGreaterThanOrEqual(4.5);
    }
  });
});
