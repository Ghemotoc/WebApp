/**
 * Tests for lib/chapterEndLine.ts: the meta words under "Next: chapter 15, The lamp room" at a
 * chapter's end (board B05, NEWLOOK-5b), with the next chapter's words since V85 (Robert,
 * 12 Dec 2026).
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { StoryPageChapter } from '../api/storyPage';

import { minutesForWords, nextChapterFacts } from './chapterEndLine';

/** The next chapter in the story page list, changed as a test needs. */
function nextChapterWith(changes: Partial<StoryPageChapter>): StoryPageChapter {
  return {
    code: 'c15',
    number: 15,
    title: 'The lamp room',
    status: 'published',
    publishedAt: '2026-12-01T10:00:00Z',
    editedAt: null,
    wordCount: 2480,
    isTranslated: true,
    ...changes,
  } as StoryPageChapter;
}

describe('nextChapterFacts', () => {
  const t = createI18n('en').getFixedT('en', 'reading');
  const now = new Date('2026-12-12T10:00:00Z');

  it('gives the next chapter its words and its minutes, as board B05 draws them', () => {
    const facts = nextChapterFacts(nextChapterWith({}), 'en', now, t);
    expect(facts.words).toBe('2,480 words');
    expect(facts.minutes).toBe('13 min');
  });

  it('leaves the words out when the next chapter has no count yet', () => {
    const facts = nextChapterFacts(nextChapterWith({ wordCount: null }), 'en', now, t);
    expect(facts.words).toBeNull();
    expect(facts.minutes).toBe('1 min');
  });
});

describe('minutesForWords', () => {
  it('counts 200 words a minute, at least one, as get_chapter() does', () => {
    expect(minutesForWords(2480)).toBe(13);
    expect(minutesForWords(0)).toBe(1);
  });
});
