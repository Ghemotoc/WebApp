/**
 * Unit tests for spaceLines (S1-E11-98).
 * Who runs it: `npm test`. What it calls: parseSampleThreads.
 */
import { describe, expect, it } from 'vitest';

import { parseSampleThreads } from './spaceLines';

describe('parseSampleThreads', () => {
  it('reads the title, who started it and what stands beside it', () => {
    expect(parseSampleThreads('Read first | inkwolf | pinned\nChapter 2 | teo_ink |')).toEqual([
      { title: 'Read first', starter: 'inkwolf', state: 'pinned' },
      { title: 'Chapter 2', starter: 'teo_ink', state: '' },
    ]);
  });

  it('leaves out a line without a title or a name, so a draft still shows', () => {
    expect(parseSampleThreads('Only a title\n | inkwolf | pinned')).toEqual([]);
  });
});
