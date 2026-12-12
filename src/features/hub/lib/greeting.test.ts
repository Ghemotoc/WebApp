/**
 * Tests for greeting.ts: the part of the day Home's greeting uses (NEWLOOK-3, board A01).
 */
import { describe, expect, it } from 'vitest';

import { partOfDay } from './greeting';

/** A moment at the given hour and minute on this machine's clock. */
function at(hour: number, minute = 0): Date {
  return new Date(2026, 11, 5, hour, minute);
}

describe('partOfDay', () => {
  it('says morning from five until just before noon', () => {
    expect(partOfDay(at(5))).toBe('morning');
    expect(partOfDay(at(11, 59))).toBe('morning');
  });

  it('says afternoon from noon until just before six', () => {
    expect(partOfDay(at(12))).toBe('afternoon');
    expect(partOfDay(at(17, 59))).toBe('afternoon');
  });

  it('says evening from six in the evening until just before five in the morning', () => {
    expect(partOfDay(at(18))).toBe('evening');
    expect(partOfDay(at(23, 30))).toBe('evening');
    expect(partOfDay(at(4, 59))).toBe('evening');
  });
});
