/**
 * Tests for placeBeforeSignIn (BUGS, Robert, 12 Dec 2026: a chapter read before signing in
 * didn't reach the Library).
 * Proves: a kept place comes back once, a place older than a day or a broken value comes back as
 * nothing, and a newer place replaces an older one. A visitor's chapter can be read without
 * forgetting it, for that story only (S1-E21-05).
 * Who runs it: `npm test` (Vitest).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  chapterKeptForVisitor,
  keepPlaceBeforeSignIn,
  takePlaceBeforeSignIn,
} from './placeBeforeSignIn';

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
    localStorage.setItem('reading-place-before-sign-in', '{not json');
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    expect(takePlaceBeforeSignIn()).toBeNull();
  });

  it('tells a visitor’s chapter for that story only, and still keeps the place', () => {
    keepPlaceBeforeSignIn(place);
    expect(chapterKeptForVisitor('salt-hours')).toBe('c1');
    expect(chapterKeptForVisitor('another-story')).toBeNull();
    expect(takePlaceBeforeSignIn()).toEqual(place);
    expect(chapterKeptForVisitor('salt-hours')).toBeNull();
  });
});
