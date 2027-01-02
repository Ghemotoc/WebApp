/**
 * Tests for the link pictures that are drawn beforehand (S1-E18-65), at the real seam: the heads of the
 * pages, the list and the files. When the first test fails, run `npm run pictures:draw`.
 */
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import {
  PICTURES_FOLDER,
  picturesList,
  wantedPictures,
} from '../scripts/link-cards/page-pictures.ts';
import { interfaceLanguages } from '../src/schemas/interfaceLanguages.ts';
import { handleAppPage } from './app-page-head.ts';
import { helpHomeHead } from './help-home-head.ts';
import { pagePicture } from './page-pictures.ts';
import storedList from './page-pictures.json';
import { pictureTagsOf } from './website-head.ts';

const site = { siteName: 'Example', origin: 'https://example.test' };
const pictures = wantedPictures();

describe('the files of the link pictures', () => {
  it('say what their pages say today (if this fails: npm run pictures:draw)', () => {
    expect(storedList).toEqual(picturesList(pictures));
  });

  it('are there for every page in every language, and no other file lies beside them', () => {
    const files = readdirSync(PICTURES_FOLDER).sort();
    expect(files).toEqual(pictures.map(({ file }) => file).sort());
    expect(pictures).toHaveLength(Object.keys(storedList).length * interfaceLanguages.length);
  });

  it('are small, so a chat shows them at once, and have the size that chats ask for', () => {
    for (const { file } of pictures) {
      const path = join(PICTURES_FOLDER, file);
      expect(statSync(path).size, file).toBeLessThan(100_000);
      const head = readFileSync(path).subarray(0, 24);
      expect([head.readUInt32BE(16), head.readUInt32BE(20)], file).toEqual([1200, 630]);
    }
  });
});

describe('the page a picture belongs to', () => {
  /** The picture's address in a page's tags. */
  const pictureIn = (html: string) => /og:image" content="([^"]+)"/u.exec(html)?.[1] ?? '';

  it('carries its own picture in its own language, with the name of the page as its text', async () => {
    const html =
      '<html lang="en"><head><title>Example</title></head><body><div id="root"></div></body></html>';
    const answer = await handleAppPage(new Request('https://example.test/de/discover'), {
      fetchIndexHtml: () => Promise.resolve(new Response(html)),
      findOpenLanguages: () => Promise.resolve([...interfaceLanguages]),
    });
    const page = await answer.text();
    expect(pictureIn(page)).toMatch(
      /^https:\/\/example\.test\/link-previews\/pages\/discover-de-/u,
    );
    expect(page).toContain('og:image:width" content="1200"');
    expect(page).toMatch(/og:image:alt" content="[^"{]+Example\."/u);
  });

  it('has the Help picture on the front page of Help', () => {
    const tags = pictureTagsOf(helpHomeHead({ country: 'ro', language: 'sv' }), site).join('');
    expect(pictureIn(tags)).toContain('/pages/help-sv-');
  });

  it('shows the general picture when it has none of its own, in English for an unknown language', () => {
    const page = { ...helpHomeHead({ country: 'ro', language: 'fr' }), picture: undefined };
    expect(pictureIn(pictureTagsOf(page, site).join(''))).toContain('/pages/general-fr-');
    expect(pagePicture('general', 'xx', site).url).toContain('/pages/general-en-');
  });

  it('never leads to a file that is missing', () => {
    for (const { page, language } of pictures) {
      const { url } = pagePicture(page, language, site);
      expect(existsSync(join('public', new URL(url).pathname)), url).toBe(true);
    }
  });
});
