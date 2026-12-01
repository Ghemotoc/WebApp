/**
 * Unit tests for Find anything's grouping (story S1-E11-43, criteria 2 and 3).
 */
import { describe, expect, it } from 'vitest';

import type { StaffSearchRecord } from '../api/staffSearch';

import { exactMatchHref, groupStaffSearchResults } from './staffSearchGroups';

/** One record as the database returns it. */
function record(kind: string, recordId: string, isExact = false): StaffSearchRecord {
  return { kind, record_id: recordId, label: recordId, detail: '', area: 'x', is_exact: isExact };
}

const pages = [
  { href: '/staff/settings', label: 'Setări' },
  { href: '/staff/users', label: 'Users' },
];

describe('groupStaffSearchResults', () => {
  it('puts pages first and each kind in its group, in a fixed order', () => {
    const groups = groupStaffSearchResults(pages, 'us', [
      record('case', 'c1'),
      record('account', 'a1'),
      record('ticket', '42'),
    ]);
    expect(groups.map((group) => group.name)).toEqual(['pages', 'accounts', 'cases', 'tickets']);
    expect(groups[0]?.items[0]?.href).toBe('/staff/users');
    expect(groups[3]?.items[0]?.href).toBe('/staff/support/42');
  });

  it('a page is found without its accents', () => {
    const groups = groupStaffSearchResults(pages, 'setari', []);
    expect(groups[0]?.items.map((item) => item.label)).toEqual(['Setări']);
  });

  it('shows at most 5 a group and leaves out a kind it can not open', () => {
    const many = Array.from({ length: 7 }, (_, index) => record('story', `s${index}`));
    const groups = groupStaffSearchResults([], 'xy', [...many, record('chapter', 'z')]);
    expect(groups).toHaveLength(1);
    expect(groups[0]?.items).toHaveLength(5);
  });
});

describe('exactMatchHref', () => {
  it('opens the exact code, and nothing when no code is exact', () => {
    const exact = groupStaffSearchResults([], 'R-1', [record('case', 'id-1', true)]);
    expect(exactMatchHref(exact)).toBe('/staff/moderation/cases/id-1');
    expect(exactMatchHref(groupStaffSearchResults([], 'R-', [record('case', 'id-1')]))).toBeNull();
  });
});
