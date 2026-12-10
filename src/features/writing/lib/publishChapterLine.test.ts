/**
 * Tests for the line under the Publish chapter dialog's heading (board D06; NEWLOOK-7b).
 */
import { describe, expect, it } from 'vitest';

import { publishChapterLine } from './publishChapterLine';

describe('publishChapterLine (board D06)', () => {
  it('joins the title, the words and the rating with middots, as the board draws it', () => {
    expect(
      publishChapterLine({ title: 'Between floors', words: '1,240 words', rating: 'Young Adult' }),
    ).toBe('Between floors · 1,240 words · Young Adult');
  });

  it('leaves out a title of spaces alone', () => {
    expect(publishChapterLine({ title: '   ', words: '12 words', rating: 'Adult' })).toBe(
      '12 words · Adult',
    );
  });

  it('leaves out the rating while the story loads', () => {
    expect(publishChapterLine({ title: 'Spring', words: '1 word', rating: null })).toBe(
      'Spring · 1 word',
    );
  });
});
