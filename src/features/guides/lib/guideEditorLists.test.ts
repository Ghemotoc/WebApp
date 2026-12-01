/**
 * Unit tests for the lists of Staff › Guides (story GUIDES-4): a draft waiting for review leaves
 * Drafts for Waiting for review, and a live guide whose review day has come is Due for review.
 */
import { describe, expect, it } from 'vitest';

import type { GuideReview, GuideVersion } from '../api/staff/guideEditor';

import { entriesOfTab, guideEditorEntries } from './guideEditorLists';

/**
 * A stored guide version.
 *
 * @returns the version
 */
function version(overrides: Partial<GuideVersion>): GuideVersion {
  return {
    id: 'v1',
    kind: 'guide',
    entryKey: 'how-to-start-a-story',
    marketCode: '',
    languageCode: 'en',
    content: {},
    status: 'draft',
    isRemoval: false,
    showFrom: null,
    showUntil: null,
    publishedAt: null,
    updatedAt: '2026-12-01T10:00:00Z',
    savedBy: 'writer-id',
    ...overrides,
  };
}

const today = '2026-12-01';

describe('guideEditorEntries and entriesOfTab', () => {
  it('a draft waiting for review is under Waiting for review, not Drafts', () => {
    const review: GuideReview = {
      versionId: 'v1',
      state: 'waiting',
      askedBy: 'writer-id',
      noteText: null,
    };
    const entries = guideEditorEntries([version({})], [review], today);
    expect(entriesOfTab(entries, 'drafts', today)).toHaveLength(0);
    expect(entriesOfTab(entries, 'waiting', today).map((entry) => entry.entryKey)).toEqual([
      'how-to-start-a-story',
    ]);
    expect(entries[0]?.draftSavedBy).toBe('writer-id');
  });

  it('a draft sent back stays in Drafts with its note', () => {
    const review: GuideReview = {
      versionId: 'v1',
      state: 'sent_back',
      askedBy: 'w',
      noteText: 'Shorter.',
    };
    const entries = guideEditorEntries([version({})], [review], today);
    expect(entriesOfTab(entries, 'drafts', today)[0]?.review?.noteText).toBe('Shorter.');
  });

  it('a live guide whose review day has come is due for review; a later one is not', () => {
    const due = version({
      id: 'v2',
      status: 'published',
      showFrom: '2026-11-01',
      content: { reviewBy: '2026-11-30' },
    });
    const later = version({
      id: 'v3',
      entryKey: 'later',
      status: 'published',
      showFrom: '2026-11-01',
      content: { reviewBy: '2027-05-28' },
    });
    const entries = guideEditorEntries([due, later], [], today);
    expect(entriesOfTab(entries, 'published', today)).toHaveLength(2);
    expect(entriesOfTab(entries, 'due', today).map((entry) => entry.entryKey)).toEqual([
      'how-to-start-a-story',
    ]);
  });

  it('areas and authors have their own tabs', () => {
    const entries = guideEditorEntries(
      [
        version({ kind: 'guide_area', entryKey: 'start' }),
        version({ id: 'v4', kind: 'guide_author', entryKey: 'robert' }),
      ],
      [],
      today,
    );
    expect(entriesOfTab(entries, 'areas', today).map((entry) => entry.entryKey)).toEqual(['start']);
    expect(entriesOfTab(entries, 'authors', today).map((entry) => entry.entryKey)).toEqual([
      'robert',
    ]);
    expect(entriesOfTab(entries, 'drafts', today)).toHaveLength(0);
  });
});
