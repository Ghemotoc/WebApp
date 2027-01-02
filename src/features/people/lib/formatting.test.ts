/**
 * Tests for the profile page's formatters (story S1-E5-05).
 */
import { describe, expect, it } from 'vitest';

import { inTimeZone } from '@/test/viewerTimeZone';

import { formatJoinedMonth, formatStatNumber, initialsOf } from './formatting';

describe('formatJoinedMonth', () => {
  it('says the month and year someone joined, in English', () => {
    expect(formatJoinedMonth('2026-05-12T10:00:00Z', 'en')).toBe('May 2026');
  });

  it('says it in Romanian too', () => {
    expect(formatJoinedMonth('2026-05-12T10:00:00Z', 'ro')).toBe('mai 2026');
  });

  it('uses the viewer’s own calendar, so 22:30 UTC on 31 May is June in Bucharest and May in London', () => {
    inTimeZone('Europe/Bucharest', () => {
      expect(formatJoinedMonth('2026-05-31T22:30:00Z', 'en')).toBe('June 2026');
    });
    inTimeZone('Europe/London', () => {
      expect(formatJoinedMonth('2026-05-31T22:30:00Z', 'en')).toBe('May 2026');
    });
  });
});

describe('formatStatNumber', () => {
  it('shows small numbers exactly', () => {
    expect(formatStatNumber(1284, 'en')).toBe('1,284');
  });

  it('shortens large numbers', () => {
    expect(formatStatNumber(19_000, 'en')).toBe('19k');
  });
});

describe('initialsOf', () => {
  it('takes the first letters of the first two words', () => {
    expect(initialsOf('Ana Maria Pop')).toBe('AM');
  });

  it('takes one letter of a single word, keeping Romanian letters', () => {
    expect(initialsOf('ștefan')).toBe('Ș');
  });

  it('keeps a letter whole in Hindi, Bengali and Thai', () => {
    expect(initialsOf('क्षमा शर्मा')).toBe('क्षश');
    expect(initialsOf('হিমেল')).toBe('হি');
    expect(initialsOf('แก้ว')).toBe('แก้');
  });
});
