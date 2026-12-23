/**
 * Tests for pictureCardLines (S1-E11-92): the lines staff type for the picture cards.
 * Calls: parsePictureCards.
 */
import { describe, expect, it } from 'vitest';

import { parsePictureCards, splitNameMarks } from './pictureCardLines';

describe('parsePictureCards', () => {
  it('reads the title, the words, the picture and its items', () => {
    expect(parsePictureCards('A cast list | Up to 60 characters. | list | Mara ; Teo')).toEqual([
      {
        title: 'A cast list',
        words: 'Up to 60 characters.',
        picture: 'list',
        items: ['Mara', 'Teo'],
        tint: undefined,
      },
    ]);
  });

  it('reads the card’s own tint at the end, and leaves an unknown one out (S1-E11-93)', () => {
    const cards = parsePictureCards('A | B | cover | C | sky\nD | E | byline | F ; G | orange');
    expect(cards.map((card) => card.tint)).toEqual(['sky', undefined]);
    expect(cards[1]?.items).toEqual(['F', 'G']);
  });

  it('reads a list with ticks (S1-E11-99)', () => {
    expect(parsePictureCards('A | B | checks | C ; D')[0]?.picture).toBe('checks');
  });

  it('leaves out a line with no title or with a picture the page can’t draw', () => {
    expect(parsePictureCards(' | Words | list | One\nTitle | Words | film | One\n')).toEqual([]);
  });

  it('finds the name a sentence links to (S1-E11-97)', () => {
    expect(splitNameMarks('Is [[Mara Rus]] ever wrong?')).toEqual([
      { words: 'Is ', isName: false },
      { words: 'Mara Rus', isName: true },
      { words: ' ever wrong?', isName: false },
    ]);
  });
});
