/**
 * Tests for the list of files the first page needs (SPEED-2). The browser script that reads it is
 * tested in src/test/startFiles.test.ts, beside the app's own rules it repeats.
 */
import { describe, expect, it } from 'vitest';

import { startFilesListOf, startFilesScript } from './start-files';

describe('the list of files the build makes', () => {
  it('stops the build when a listed page no longer exists', () => {
    expect(() => startFilesListOf([], '<html></html>')).toThrow(/update startPages/);
  });

  it('is written into the browser script', () => {
    const list = { files: ['a$&.js'], languages: ['en'], english: [0], everyPage: [], pages: [] };
    expect(startFilesScript(list)).toContain(`const list = ${JSON.stringify(list)}`);
  });
});
