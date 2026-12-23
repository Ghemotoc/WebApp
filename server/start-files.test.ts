/**
 * Tests for the list of files the first page needs (SPEED-2). The browser script that reads it is
 * tested in src/test/startFiles.test.ts, beside the app's own rules it repeats.
 */
import { describe, expect, it } from 'vitest';

import {
  everyPageModules,
  firstTextSources,
  startFilesAddress,
  startFilesListOf,
  startFilesScript,
  startPages,
} from './start-files';

describe('the list of files the build makes', () => {
  it('stops the build when a listed page no longer exists', () => {
    expect(() => startFilesListOf([], '<html></html>')).toThrow(/update the lists/);
  });

  /** A small build: one file for every page and text the lists name, except the one left out. */
  function builtFiles(leftOut?: string) {
    const pages = startPages.flatMap((page) => page.modules).concat(everyPageModules);
    const sources = [...pages.map(({ source }) => source), ...Object.values(firstTextSources)];
    return sources
      .filter((source) => source !== leftOut)
      .map((source) => ({
        type: 'chunk',
        fileName: `assets/${source.split('/').at(-1)}.js`,
        facadeModuleId: `/app/${source}`,
      }));
  }

  it("names each language's text, so it comes with the app's files (SPEED-3)", () => {
    const { sets, texts } = startFilesListOf(builtFiles(), '<html></html>');
    expect(texts.ro?.map((number) => sets[number])).toEqual(['romanianFirstText.ts']);
    expect(texts.en?.map((number) => sets[number])).toEqual(['englishFirstText.ts']);
  });

  it('names files that always go together once, as one set, and leaves out what every page has', () => {
    const build = builtFiles().map((file) =>
      file.fileName.startsWith('assets/HelpC') || file.fileName.startsWith('assets/HelpP')
        ? { ...file, imports: ['assets/help.js', 'assets/words.js', 'assets/react.js'] }
        : file,
    );
    const index = '<link rel="modulepreload" href="/assets/react.js">';
    const shared = ['help', 'words', 'react'].map((name) => ({
      type: 'chunk',
      fileName: `assets/${name}.js`,
    }));

    const { sets, pages } = startFilesListOf([...build, ...shared], index);

    const both = sets.findIndex((names) => names.split(' ').sort().join() === 'help,words');
    expect(both).toBeGreaterThanOrEqual(0);
    expect(sets.join(' ')).not.toContain('react');
    const helpPages = pages.filter(({ address }) => address.startsWith('^/help'));
    for (const { groups } of helpPages) {
      expect(groups.flatMap((group) => group.sets)).toContain(both);
    }
  });

  it("stops the build when a language's text has no file of its own", () => {
    const build = builtFiles(firstTextSources.en);
    expect(() => startFilesListOf(build, '<html></html>')).toThrow(/englishFirstText/);
  });

  it('is written into the browser script', () => {
    const list = {
      sets: ['a$&'],
      languages: ['en'],
      texts: { ro: [], en: [0] },
      everyPage: [],
      pages: [],
    };
    expect(startFilesScript(list)).toContain(`const list = ${JSON.stringify(list)}`);
  });
});

describe("the script's address (S1-E1-15)", () => {
  it('changes when a file gets a new name, and not when only the order does', () => {
    const address = startFilesAddress(['assets/a-1.js', 'assets/b-1.js']);
    expect(address).toMatch(/^\/start-files\.js\?v=[0-9a-f]{8}$/);
    expect(startFilesAddress(['assets/b-1.js', 'assets/a-1.js'])).toBe(address);
    expect(startFilesAddress(['assets/a-2.js', 'assets/b-1.js'])).not.toBe(address);
  });
});
