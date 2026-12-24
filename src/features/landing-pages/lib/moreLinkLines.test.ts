/**
 * Tests for moreLinkLines (S1-E11-100): the lines staff type for the links to other pages.
 * Calls: parseMoreLinks.
 */
import { describe, expect, it } from 'vitest';

import { parseMoreLinks } from './moreLinkLines';

describe('parseMoreLinks', () => {
  it('reads the name, the words and the address', () => {
    expect(parseMoreLinks('Plays | Type a scene | /c/plays')).toEqual([
      { name: 'Plays', words: 'Type a scene', address: '/c/plays' },
    ]);
  });

  it('leaves out a line with no name and an address on another site', () => {
    expect(
      parseMoreLinks(
        ' | Words | /c/plays\nElsewhere | Words | //elsewhere.example\nA | b | https://a.b',
      ),
    ).toEqual([]);
  });
});
