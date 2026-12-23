/**
 * Tests for the lists of files next to each page the app loads on demand (S1-E4-13, SPEED-3).
 */
import { describe, expect, it } from 'vitest';

import { filesOfTheEntry } from './entry-preloads';

describe('the files every page already has', () => {
  it("are the app's entry and all it imports, however deep, and no page's own", () => {
    const files = [
      { type: 'chunk', fileName: 'index.js', isEntry: true, imports: ['router.js'] },
      { type: 'chunk', fileName: 'router.js', imports: ['react.js', 'index.js'] },
      { type: 'chunk', fileName: 'react.js' },
      { type: 'chunk', fileName: 'HelpPage.js', imports: ['react.js', 'help.js'] },
    ];
    expect([...filesOfTheEntry(files)].sort()).toEqual(['index.js', 'react.js', 'router.js']);
  });

  it('are none when the build has no entry', () => {
    expect(filesOfTheEntry([{ type: 'asset', fileName: 'index.css' }]).size).toBe(0);
  });
});
