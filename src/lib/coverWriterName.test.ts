/** Tests for coverWriterName (canvas V92 and V94): pen name, else @username. */
import { describe, expect, it } from 'vitest';

import { coverWriterName } from './coverWriterName';

describe('coverWriterName', () => {
  it('writes a chosen pen name as it is', () => {
    expect(coverWriterName({ handle: 'inkwolf', displayName: 'Lia Writes' })).toBe('Lia Writes');
  });

  it('gives a writer with no pen name their username with an @', () => {
    expect(coverWriterName({ handle: 'inkwolf', displayName: 'inkwolf' })).toBe('@inkwolf');
  });

  it('never adds a second @', () => {
    expect(coverWriterName({ handle: 'inkwolf', displayName: '@inkwolf' })).toBe('@inkwolf');
  });

  it('writes a classic’s author as the database gives it', () => {
    expect(coverWriterName({ handle: 'classics', displayName: 'James Joyce' })).toBe('James Joyce');
  });
});
