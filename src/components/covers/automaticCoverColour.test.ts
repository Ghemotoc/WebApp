/**
 * The link preview cards draw an automatic cover in the colour the site draws it (NEWLOOK-13b;
 * Robert, 11 Dec 2026). The database works the colour out from the story's ID in
 * automatic_cover_background() (migration 20270205101029), a copy of automaticCoverFor()'s hash.
 * pgTAP 498 checks the same fixed IDs give the same colours there, so if this test fails after a
 * change to the automatic covers, change automatic_cover_background() too.
 */
import { describe, expect, it } from 'vitest';

import { automaticCoverFor, automaticDesignKeys } from './automaticCover';
import { coverDesigns } from './coverDesigns';

/** The IDs and colours pgTAP 498 checks against automatic_cover_background(). */
const fixedIds: ReadonlyArray<[string, string]> = [
  ['00000000-0000-4000-8000-000000000001', 'ink'],
  ['a4980000-0000-4000-8000-000000000001', 'pink'],
  ['ffffffff-ffff-4fff-bfff-ffffffffffff', 'sky'],
  ['12345678-90ab-4cde-8f01-234567890abc', 'pink'],
  ['9b2e7c1d-4a5f-4e6b-8c7d-0e1f2a3b4c5d', 'sky'],
];

describe('the automatic cover colour the link preview cards use', () => {
  it('gives the same colour for the IDs the database test checks', () => {
    for (const [storyId, colour] of fixedIds) {
      expect(automaticCoverFor(storyId).background).toBe(colour);
    }
  });

  it('keeps the seven designs, in the order automatic_cover_background() lists their colours', () => {
    const backgrounds = automaticDesignKeys.map(
      (key) => coverDesigns.find((design) => design.key === key)?.background,
    );
    expect(backgrounds).toEqual(['ink', 'pink', 'sky', 'sky', 'ink', 'sky', 'pink']);
  });
});
