/**
 * Unit tests for the Guides home's new parts (NEWLOOK-4d, board A11): the icon each area card
 * shows and the guides under "New this month".
 */
import { describe, expect, it } from 'vitest';

import type { GuideContent } from '@/schemas/guides';

import type { GuideAreaEntry, GuideEntry } from './arrangeGuides';
import { newThisMonth, newThisMonthMost } from '@/lib/guideOrder';

import { areaIconOf } from './guidesHome';

/** A live guide shown from a day. */
function guide(entryKey: string, showFrom: string): GuideEntry {
  return {
    entryKey,
    marketCode: '',
    languageCode: 'en',
    showFrom,
    showUntil: null,
    content: { area: 'start', order: 1 } as unknown as GuideContent,
  };
}

/** A live area, with or without staff's icon. */
function area(entryKey: string, icon?: GuideAreaEntry['content']['icon']): GuideAreaEntry {
  return {
    entryKey,
    marketCode: '',
    languageCode: 'en',
    showFrom: '2026-11-28',
    showUntil: null,
    content: { title: entryKey, summary: '', order: 1, icon },
  };
}

describe('areaIconOf', () => {
  it('uses the icon staff picked', () => {
    expect(areaIconOf(area('start', 'quote'))).toBe('quote');
  });

  it('gives a launch area the board’s icon when staff picked none', () => {
    expect(areaIconOf(area('characters'))).toBe('people');
    expect(areaIconOf(area('edit-and-share'))).toBe('send');
  });

  it('gives any other area the open book', () => {
    expect(areaIconOf(area('worldbuilding'))).toBe('book');
  });
});

describe('newThisMonth', () => {
  const today = new Date(2026, 11, 6);

  it('lists the guides shown from this month, newest first', () => {
    const guides = [
      guide('old', '2026-11-28'),
      guide('first', '2026-12-01'),
      guide('newest', '2026-12-05'),
    ];
    expect(newThisMonth(guides, today).map((entry) => entry.entryKey)).toEqual(['newest', 'first']);
  });

  it('keeps the same order for two guides out on the same day', () => {
    const guides = [guide('b-guide', '2026-12-02'), guide('a-guide', '2026-12-02')];
    expect(newThisMonth(guides, today).map((entry) => entry.entryKey)).toEqual([
      'a-guide',
      'b-guide',
    ]);
  });

  it('shows at most four', () => {
    const guides = ['a', 'b', 'c', 'd', 'e'].map((key) => guide(key, '2026-12-03'));
    expect(newThisMonth(guides, today)).toHaveLength(newThisMonthMost);
  });

  it('lists nothing in a month with no new guide', () => {
    expect(newThisMonth([guide('old', '2026-11-02')], today)).toEqual([]);
  });
});
