/**
 * Tests for secondAdPlace: where the Read page's second banner goes (user story 1.4; board A04 of
 * the website new look, NEWLOOK-4).
 */
import { describe, expect, it } from 'vitest';

import { secondAdPlace } from './secondAdPlace';

describe('secondAdPlace', () => {
  it('puts the banner after the third row, Classics on the board, when a fourth row follows', () => {
    expect(secondAdPlace(['following', 'popular', 'classics', 'writers', 'categories'])).toEqual({
      kind: 'afterRow',
      index: 2,
    });
  });

  it('places it after the third row for a visitor too, whose page has no follows row', () => {
    expect(secondAdPlace(['popular', 'classics', 'writers', 'categories'])).toEqual({
      kind: 'afterRow',
      index: 2,
    });
  });

  it('leaves it out when the page has three rows or fewer', () => {
    expect(secondAdPlace(['popular', 'classics', 'writers'])).toEqual({ kind: 'none' });
  });
});
