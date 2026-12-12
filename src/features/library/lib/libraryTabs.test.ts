/** The Library's tabs read from and written to the address (NEWLOOK-6, board C01). */
import { describe, expect, it } from 'vitest';

import { libraryTabAddress, libraryTabFrom } from './libraryTabs';

describe('the Library tabs', () => {
  it('opens on Shelves when the address names no tab or an unknown one', () => {
    expect(libraryTabFrom(null)).toBe('shelves');
    expect(libraryTabFrom('nonsense')).toBe('shelves');
  });

  it('reads the tab the address names', () => {
    expect(libraryTabFrom('history')).toBe('history');
  });

  it('gives Shelves the plain address and the others a ?tab=', () => {
    expect(libraryTabAddress('shelves')).toBe('/library');
    expect(libraryTabAddress('following')).toBe('/library?tab=following');
  });
});
