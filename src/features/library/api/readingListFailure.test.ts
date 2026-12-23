/**
 * Tests for readingListFailureKey (SHELF-18): a refused public bookshelf says why, and an unknown
 * refusal falls back to the general words.
 */
import { describe, expect, it } from 'vitest';

import { ReadingListChangeError, readingListFailureKey } from './readingLists';

describe('readingListFailureKey', () => {
  it('a public bookshelf refused under 18 names the age rule', () => {
    const error = new ReadingListChangeError('refused', 'public_needs_18');
    expect(readingListFailureKey(error)).toBe('lists.errors.publicNeeds18');
  });

  it('a refusal nobody has words for says it did not save', () => {
    expect(readingListFailureKey(new ReadingListChangeError('refused', 'something_else'))).toBe(
      'lists.errors.saveFailed',
    );
  });
});
