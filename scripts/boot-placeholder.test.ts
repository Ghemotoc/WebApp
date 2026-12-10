/**
 * Tests for the start-up placeholder in index.html (skeleton screens; Robert, 10 Dec 2026,
 * 19:16 UTC: grey blocks while the site loads, never raw words).
 *
 * Why here: index.html is plain HTML outside src/, so nothing imports it. Its placeholder repeats a
 * few colours of src/styles/tokens.css by hand (it must draw before any style sheet arrives), so
 * this test keeps the two the same, and checks the placeholder sits where the hiding rule and the
 * server's injectIntoRoot expect it.
 * What it proves: the day and night block, page and shine colours match tokens.css; the placeholder
 * comes after #root, is hidden from screen readers and is hidden once #root holds the app's <div>;
 * the sweep stops under "Reduce motion" and "Less motion" and runs right to left on a right-to-left
 * page; without JavaScript the page's own words show instead; and the server can still write those
 * words into #root.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import { injectIntoRoot } from '../server/link-preview';

/**
 * Reads a file of the project.
 *
 * @param path - the file's path from the project's root
 * @returns the file's text
 */
function projectFile(path: string): string {
  return readFileSync(fileURLToPath(new URL(`../${path}`, import.meta.url)), 'utf8');
}

const indexHtml = projectFile('index.html');
const tokensCss = projectFile('src/styles/tokens.css');

/**
 * Reads every value a custom property is given in a text, in order.
 *
 * @param text - the CSS (or HTML with a style block) to read
 * @param name - the property, for example --skeleton
 * @returns the values, trimmed, as written
 */
function valuesOf(text: string, name: string): string[] {
  const pattern = new RegExp(`${name}:\\s*([^;]+);`, 'g');
  return Array.from(text.matchAll(pattern), (match) => (match[1] ?? '').trim());
}

describe('the start-up placeholder in index.html', () => {
  it('draws its blocks in the colours of --skeleton by day and at night', () => {
    const [dayBlock, nightBlock] = valuesOf(tokensCss, '--skeleton');
    expect(valuesOf(indexHtml, '--bsk-block')).toEqual([dayBlock, nightBlock]);
  });

  it('draws its sweep in the colours of --skeleton-shine by day and at night', () => {
    const [dayShine, nightShine] = valuesOf(tokensCss, '--skeleton-shine');
    expect(valuesOf(indexHtml, '--bsk-shine')).toEqual([dayShine, nightShine]);
  });

  it('paints the page white by day and #0e0e10 at night, like --paper', () => {
    expect(valuesOf(indexHtml, '--bsk-page')).toEqual(['#ffffff', '#0e0e10']);
  });

  it('sits right after #root, hidden from screen readers', () => {
    expect(indexHtml).toMatch(
      /<div id="root"><\/div>\s*<!--[\s\S]*?-->\s*<div id="boot-skeleton" aria-hidden="true">/,
    );
  });

  it('hides itself once #root holds the app', () => {
    expect(indexHtml).toContain('#root:has(> div) ~ #boot-skeleton');
  });

  it('stops its sweep under Reduce motion and Less motion', () => {
    expect(indexHtml).toMatch(
      /prefers-reduced-motion: reduce\)\s*\{\s*\.bsk::after\s*\{\s*display: none;/,
    );
    expect(indexHtml).toMatch(/\[data-motion='less'\] \.bsk::after\s*\{\s*display: none;/);
  });

  it('runs its sweep right to left on a right-to-left page', () => {
    expect(indexHtml).toMatch(/\[dir='rtl'\] \.bsk::after\s*\{[^}]*animation-name: bsk-sweep-rtl;/);
  });

  it('shows the page words and no placeholder when JavaScript is off', () => {
    const noscript = /<noscript>([\s\S]*?)<\/noscript>/.exec(indexHtml)?.[1] ?? '';
    expect(noscript).toMatch(/#boot-skeleton\s*\{\s*display: none;/);
    expect(noscript).toContain('html body #root > :not(div)');
  });

  it('still lets the server write the page words into #root', () => {
    const page = injectIntoRoot(indexHtml, '<main><h1>Title</h1></main>');
    expect(page).toContain('<div id="root"><main><h1>Title</h1></main></div>');
  });
});
