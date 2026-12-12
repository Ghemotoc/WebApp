/**
 * Tests for shuffle (Robert, 12 Dec 2026: home rows shuffle on every refresh).
 */
import { renderHook } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { seededRandom, shuffledCopy, useShuffledOnce } from './shuffle';

const tenItems = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j'];

describe('shuffledCopy', () => {
  it('keeps every item exactly once and leaves the list itself alone', () => {
    const shuffled = shuffledCopy(tenItems, seededRandom(7));
    expect([...shuffled].sort()).toEqual(tenItems);
    expect(tenItems[0]).toBe('a');
  });

  it('gives the same order for the same seed and another order for another seed', () => {
    expect(shuffledCopy(tenItems, seededRandom(1))).toEqual(
      shuffledCopy(tenItems, seededRandom(1)),
    );
    expect(shuffledCopy(tenItems, seededRandom(1))).not.toEqual(
      shuffledCopy(tenItems, seededRandom(2)),
    );
  });
});

describe('useShuffledOnce', () => {
  it('keeps one order across re-renders of the same page load', () => {
    const { result, rerender } = renderHook(() => useShuffledOnce(tenItems));
    const first = result.current;
    rerender();
    expect(result.current).toEqual(first);
  });

  it('keeps the list order when shuffling is off, as Trending does', () => {
    const { result } = renderHook(() => useShuffledOnce(tenItems, false));
    expect(result.current).toEqual(tenItems);
  });

  it('gives an empty list while the stories load', () => {
    const { result } = renderHook(() => useShuffledOnce<string>(undefined));
    expect(result.current).toEqual([]);
  });
});
