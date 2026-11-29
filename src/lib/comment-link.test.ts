/**
 * Tests for comment-link (E11): the hash a notification builds and the reader reads back.
 */
import { describe, expect, it } from 'vitest';

import { commentElementId, commentHash, commentIdFromHash } from './comment-link';

const commentId = '43600000-0000-4000-8000-0000000000c1';

describe('comment-link', () => {
  it('builds the hash and the element ID from the comment ID', () => {
    expect(commentHash(commentId)).toBe(`#comment-${commentId}`);
    expect(commentElementId(commentId)).toBe(`comment-${commentId}`);
  });

  it('reads the comment ID back from its hash', () => {
    expect(commentIdFromHash(commentHash(commentId))).toBe(commentId);
  });

  it('ignores a hash that is not a comment link', () => {
    expect(commentIdFromHash('#paragraph-4')).toBeNull();
    expect(commentIdFromHash('#comment-')).toBeNull();
    expect(commentIdFromHash('#comment-not-an-id')).toBeNull();
    expect(commentIdFromHash('')).toBeNull();
  });
});
