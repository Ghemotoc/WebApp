/**
 * Tests for placeBeforeSignIn (BUGS, Robert, 12 Dec 2026: a chapter read before signing in
 * didn't reach the Library).
 * Proves: a kept place comes back once, a place older than a day or a broken value comes back as
 * nothing, and a newer place replaces an older one.
 * Who runs it: `npm test` (Vitest).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { keepPlaceBeforeSignIn, takePlaceBeforeSignIn } from './placeBeforeSignIn';

const place = {
  storySlug: 'salt-hours',
  chapterCode: 'c1',
  percent: 42,
  deviceKind: 'computer' as const,
};

afterEach(() => {
  localStorage.clear();
  vi.useRealTimers();
});

describe('placeBeforeSignIn', () => {
  it('gives back the kept place once, then nothing', () => {
    keepPlaceBeforeSignIn(place);
    expect(takePlaceBeforeSignIn()).toEqual(place);
    expect(takePlaceBeforeSignIn()).toBeNull();
  });

  it('keeps only the newest place', () => {
    keepPlaceBeforeSignIn(place);
    keepPlaceBeforeSignIn({ ...place, chapterCode: 'c2', percent: 10 });
    expect(takePlaceBeforeSignIn()).toEqual({ ...place, chapterCode: 'c2', percent: 10 });
  });

  it('drops a place kept more than a day ago', () => {
    vi.useFakeTimers();
    keepPlaceBeforeSignIn(place);
    vi.advanceTimersByTime(25 * 60 * 60 * 1000);
    expect(takePlaceBeforeSignIn()).toBeNull();
  });

  it('gives nothing back for a broken stored value', () => {
    localStorage.setItem('ghemotoc:place-before-sign-in', '{not json');
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    expect(takePlaceBeforeSignIn()).toBeNull();
  });
});
