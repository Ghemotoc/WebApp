/**
 * Tests for useRatingsIMayGive (bundle ADMIN-2, part e1; ADULT-18a): which ratings each age
 * group is offered, and that 18+ stays away until the age is known.
 */
import { renderHook } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { useMyAgeBand, type AgeBand } from '@/features/account/hooks/useMyAgeBand';

import { useRatingsIMayGive } from './useRatingsIMayGive';

vi.mock('@/features/account/hooks/useMyAgeBand', () => ({ useMyAgeBand: vi.fn() }));

/** What the hook answers for a writer in this age group. */
function choicesFor(ageBand: AgeBand | null) {
  vi.mocked(useMyAgeBand).mockReturnValue(ageBand);
  return renderHook(() => useRatingsIMayGive()).result.current;
}

describe('useRatingsIMayGive', () => {
  it('a writer of 18 and over may give every rating', () => {
    expect(choicesFor('18_plus')).toEqual({
      ratings: ['all_ages', '13_plus', '16_plus', '18_plus'],
      limit: null,
    });
  });

  it('a writer of 16 or 17 may give everything but Adult', () => {
    expect(choicesFor('16_to_17')).toEqual({
      ratings: ['all_ages', '13_plus', '16_plus'],
      limit: 'under_18',
    });
  });

  it.each(['under_13', '13_to_15'] as const)('a writer in %s may give only Everyone', (band) => {
    expect(choicesFor(band)).toEqual({ ratings: ['all_ages', '13_plus'], limit: 'under_16' });
  });

  it('while the age is not known Adult is not offered, and no age limit is claimed', () => {
    expect(choicesFor(null)).toEqual({
      ratings: ['all_ages', '13_plus', '16_plus'],
      limit: null,
    });
  });
});
