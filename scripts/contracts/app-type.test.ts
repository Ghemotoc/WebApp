/**
 * Tests for the app type scale generator (APPS-2g): the website's type-* styles become the apps'
 * text styles, with phone sizes, and nothing but px reaches the apps.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { appNameFiles } from './app-theme';
import {
  buildTypeFiles,
  kotlinDouble,
  kotlinStyleName,
  readTypeStyle,
  typeScaleFile,
  typeStyles,
} from './app-type';

const root = process.cwd();

describe('app type scale', () => {
  it('reads a style with its role, sizes, weight and spacing', () => {
    const block = `font-family: var(--font-heading); font-size: 34px; line-height: 38px;
      font-weight: 600; letter-spacing: -0.01em;`;
    expect(readTypeStyle('title', block)).toEqual({
      name: 'title',
      role: 'Heading',
      sizePx: 34,
      lineHeightPx: 38,
      weight: 600,
      letterSpacingEm: -0.01,
      isCapitals: false,
    });
  });

  it('refuses a size that is not px', () => {
    const block =
      'font-family: var(--font-body); font-size: 1rem; line-height: 24px; font-weight: 400;';
    expect(() => readTypeStyle('body', block)).toThrow(/px/);
  });

  it('refuses a font the apps do not know', () => {
    const block =
      'font-family: var(--font-wordmark); font-size: 20px; line-height: 24px; font-weight: 700;';
    expect(() => readTypeStyle('logo', block)).toThrow(/font/);
  });

  it('adds a phone style for a style with a phone size', () => {
    const css = readFileSync(join(root, 'src/styles/index.css'), 'utf8');
    const reading = typeStyles(css).find((style) => style.name === 'reading-phone');
    expect(reading).toMatchObject({ role: 'Story', sizePx: 17, lineHeightPx: 28 });
  });

  it('writes Kotlin names and Double literals', () => {
    expect(kotlinStyleName('display-hero-m')).toBe('displayHeroM');
    expect(kotlinDouble(0)).toBe('0.0');
    expect(kotlinDouble(-0.03)).toBe('-0.03');
  });

  it('writes the app name from the brand config, not by hand', () => {
    for (const contents of appNameFiles().values()) expect(contents).toContain('ghemotoc');
  });

  it('matches the committed file', () => {
    const contents = buildTypeFiles(root).get(typeScaleFile);
    expect(readFileSync(join(root, typeScaleFile), 'utf8')).toBe(contents);
  });
});
