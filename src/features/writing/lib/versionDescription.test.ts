/**
 * Tests for versionDescription (NEWLOOK-7b, board D20): the line under History's box eyebrow.
 */
import type { TFunction } from 'i18next';
import { describe, expect, it } from 'vitest';

import type { ChapterVersionSummary } from '../api/chapterHistory';

import { versionDescription } from './versionDescription';

/** A stand-in for the translations: the key, then the day when there is one. */
const t = ((key: string, options?: { day?: string }) =>
  options?.day === undefined ? key : `${key}:${options.day}`) as unknown as TFunction;

/** A version kept at a fixed moment. */
function version(
  id: string,
  reason: ChapterVersionSummary['reason'],
  createdAt: string,
): ChapterVersionSummary {
  return { id, reason, createdAt, wordCount: 10 };
}

const today = new Date().toISOString();
const versions = [
  version('a', 'autosave', today),
  version('b', 'published', today),
  version('c', 'autosave', '2026-01-02T10:00:00Z'),
  version('d', 'published', '2026-01-01T10:00:00Z'),
];

describe('versionDescription', () => {
  it('says an autosave is the draft as it stood then', () => {
    expect(
      versionDescription(t, 'en', {
        version: versions[0] as ChapterVersionSummary,
        versions,
        isPublished: true,
      }),
    ).toBe('history.describe.autosave');
  });

  it('says the newest published text is what readers see now, or saw last once unpublished', () => {
    const newest = versions[1] as ChapterVersionSummary;
    expect(versionDescription(t, 'en', { version: newest, versions, isPublished: true })).toBe(
      'history.describe.publishedNow',
    );
    expect(versionDescription(t, 'en', { version: newest, versions, isPublished: false })).toBe(
      'history.describe.publishedLast',
    );
  });

  it('says an older published text is what readers saw until the next publish', () => {
    expect(
      versionDescription(t, 'en', {
        version: versions[3] as ChapterVersionSummary,
        versions,
        isPublished: true,
      }),
    ).toBe('history.describe.publishedUntil:today');
  });
});
