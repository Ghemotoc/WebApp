/**
 * Covers drawn at exact widths, and what is wrong with the words on them (story S1-E3-21).
 *
 * The covers are the markup of DrawnCover (src/components/covers/DrawnCover.tsx) put into an open
 * page, so the site's own styles and fonts draw them; the steps come from the same function the
 * component calls. cutText.ts can't see these faults: most covers are aria-hidden, and the box
 * that cuts the words is the cover around them, not the words' own.
 * Who calls it: e2e/cover-titles.spec.ts. What it calls: coverTitleFitVariables, coverWriterFit.
 */
import type { Page } from '@playwright/test';

import {
  coverTitleFitVariables,
  coverWriterFit,
  type CoverTitleFontKey,
  type CoverTitleLook,
} from '../../src/lib/cover-title';

import { expect } from './test';

/** One cover to draw. */
export interface CoverToDraw {
  title: string;
  writer: string;
  look: CoverTitleLook;
  font: CoverTitleFontKey;
  width: number;
}

/** The classes of each look's words, as DrawnCover writes them. */
const wordsClass: Record<CoverTitleLook, string> = {
  label: 'cover-label',
  big_title: 'cover-inner cover-big',
  initial: 'cover-inner cover-initial',
};

/**
 * Reads what is wrong with the words of every drawn cover on the page.
 *
 * @param page - an open page
 * @returns one line per fault: a broken word, or words past the cover's edge
 */
export async function coverWordFaults(page: Page): Promise<string[]> {
  return page.evaluate(async () => {
    /** The words on more than one line. A hyphen, a slash or a Chinese character may end one. */
    const brokenWords = (title: HTMLElement) => {
      const text = title.firstChild as Text;
      return [...text.data.matchAll(/[\p{L}\p{M}\p{N}'’]+/gu)].flatMap((match) => {
        if (/[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]/u.test(match[0])) return [];
        const range = document.createRange();
        range.setStart(text, match.index);
        range.setEnd(text, match.index + match[0].length);
        const lines = new Set([...range.getClientRects()].map((line) => Math.round(line.top)));
        return lines.size > 1 ? [match[0]] : [];
      });
    };
    await document.fonts.ready;
    return [...document.querySelectorAll<HTMLElement>('.cover-book')].flatMap((cover) => {
      const title = cover.querySelector<HTMLElement>('.cover-words-title');
      const edge = cover.getBoundingClientRect();
      // Under 64 px a cover draws no words; a cover in a closed panel has no size.
      if (title === null || edge.width < 64) return [];
      const name = `${String(Math.round(edge.width))} px, ${cover.dataset.look ?? ''} "${title.textContent}"`;
      const words = [title, ...cover.querySelectorAll('.cover-words-by')];
      const lowest = Math.max(...words.map((part) => part.getBoundingClientRect().bottom));
      const past = Math.round(lowest - edge.bottom);
      const faults = brokenWords(title).map((word) => `${name}: "${word}" breaks`);
      if (past > 0) faults.push(`${name}: the words end ${String(past)} px under the cover`);
      if (title.scrollWidth > title.clientWidth) faults.push(`${name}: a line is too wide`);
      return faults;
    });
  });
}

/**
 * Replaces the open page with these covers, each at its exact width.
 *
 * @param page - an open page of the site, for its styles and fonts
 * @param covers - the covers to draw
 */
export async function drawCovers(page: Page, covers: CoverToDraw[]): Promise<void> {
  const drawn = covers.map((cover) => ({
    ...cover,
    wordsClass: wordsClass[cover.look],
    writerFit: String(coverWriterFit(cover.writer, cover.look)),
    isOneWord: !/\s/.test(cover.writer),
    variables: coverTitleFitVariables(cover.title, cover.look, cover.font, cover.writer),
  }));
  await page.evaluate((all) => {
    /** Makes one part of a cover. */
    const make = (className: string, text = '') => {
      const part = document.createElement('span');
      part.className = className;
      part.textContent = text;
      return part;
    };
    const covers = all.map((cover) => {
      const box = make('cover-book relative box-border block aspect-[2/3] overflow-hidden');
      box.dataset.titleFont = cover.font;
      box.dataset.look = `${cover.look}, ${cover.font}`;
      box.style.width = `${String(cover.width)}px`;
      for (const [name, value] of Object.entries(cover.variables)) {
        box.style.setProperty(name, value);
      }
      const words = make(cover.wordsClass);
      const writer = make('cover-words-by', cover.writer);
      if (cover.isOneWord) writer.dataset.oneWord = 'true';
      writer.style.setProperty('--writer-fit', cover.writerFit);
      words.append(make('cover-words-title', cover.title), ' ', writer);
      box.append(words);
      return box;
    });
    // The page's stylesheet sits in the body too: without it the covers have no size and no font.
    const parts = [...document.body.children];
    parts
      .filter((part) => !part.matches('link[rel="stylesheet"]'))
      .forEach((part) => part.remove());
    document.body.append(...covers);
  }, drawn);
  // The covers must have their real widths, or the checks on their words would prove nothing.
  const widths = await page
    .locator('.cover-book')
    .evaluateAll((all) => all.map((cover) => cover.getBoundingClientRect().width));
  expect(widths).toEqual(covers.map((cover) => cover.width));
}
