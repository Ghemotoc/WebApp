/**
 * Tests for app-forum-looks.ts (S1-E16-74): the apps' forum icons and banner colours are the
 * website's.
 */
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

import { forumIconNames } from '../../src/lib/forumIcons';

import { kotlinForumLooks, readBannerColours, readForumIconPaths } from './app-forum-looks';

const root = resolve(import.meta.dirname, '../..');

describe('forum and space looks for the apps', () => {
  it('has every icon that the website and the database allow', () => {
    const names = readForumIconPaths(root).map(([name]) => name);

    expect(names).toEqual([...forumIconNames].sort((a, b) => a.localeCompare(b)));
  });

  it('reads each banner with its flat colour and whether white stands on it', () => {
    const banners = readBannerColours(
      "export const bannerStops: Record<SpaceBanner, [string, string]> = {\n  plum: ['#672786', '#2A0E33'],\n  mint: ['#DDF3E8', '#BCE5D0'],\n};",
      "export const deepSpaceBanners: SpaceBanner[] = [\n  'plum',\n];",
    );

    expect(banners).toEqual([
      { name: 'plum', colour: '672786', isDeep: true },
      { name: 'mint', colour: 'DDF3E8', isDeep: false },
    ]);
  });

  it('refuses a colour it cannot read instead of leaving it out', () => {
    expect(() =>
      readBannerColours(
        "export const bannerStops = {\n  plum: ['red', 'blue'],\n};",
        "export const deepSpaceBanners = ['plum'];",
      ),
    ).toThrow();
  });

  it('writes one line for each icon and banner', () => {
    const source = kotlinForumLooks(
      [['bird', 'M0 0z']],
      [{ name: 'plum', colour: '672786', isDeep: true }],
    );

    expect(source).toContain('"bird" to\n        "M0 0z",');
    expect(source).toContain('"plum" to BannerLook(Color(0xFF672786), isDeep = true),');
  });
});
