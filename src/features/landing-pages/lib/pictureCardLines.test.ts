/**
 * Tests for pictureCardLines (S1-E11-92): the lines staff type for the picture cards.
 * Calls: parsePictureCards.
 */
import { describe, expect, it } from 'vitest';

import { parsePictureCards } from './pictureCardLines';

describe('parsePictureCards', () => {
  it('reads the title, the words, the picture and its items', () => {
    expect(parsePictureCards('A cast list | Up to 60 characters. | list | Mara ; Teo')).toEqual([
      {
        title: 'A cast list',
        words: 'Up to 60 characters.',
        picture: 'list',
        items: ['Mara', 'Teo'],
      },
    ]);
  });

  it('leaves out a line with no title or with a picture the page can’t draw', () => {
    expect(parsePictureCards(' | Words | list | One\nTitle | Words | film | One\n')).toEqual([]);
  });
});
