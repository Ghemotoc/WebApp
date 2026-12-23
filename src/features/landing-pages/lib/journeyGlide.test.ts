/**
 * Tests for how the About us journey's line moves (ABOUT-5b and 5e).
 * Proves: the goal follows the screen and stays inside the journey, the line never goes faster
 * than its top speed, it rests on a dot, and it never plays the part above the screen.
 */
import { describe, expect, it } from 'vitest';

import { journeyGoal, nextTip, restOnDot } from './journeyGlide';

describe('the journey line', () => {
  it('heads for 60% of the way down the screen, never outside the journey', () => {
    expect(journeyGoal(100, 2000, 1000)).toBe(500);
    // Still below the screen: nothing to draw. Long past: the whole line.
    expect(journeyGoal(1200, 2000, 1000)).toBe(0);
    expect(journeyGoal(-5000, 2000, 1000)).toBe(2000);
  });

  it('goes down at 900 px a second at most, however far the reader has jumped', () => {
    const tip = nextTip({ tip: 0, goal: 5000, screenTop: -100 }, 0.05, false);
    expect(tip).toBeCloseTo(45);
  });

  it('slows down as it gets close, and never overshoots', () => {
    const tip = nextTip({ tip: 90, goal: 100, screenTop: -100 }, 0.05, false);
    expect(tip).toBeCloseTo(92.5);
  });

  it('stands still while it rests on a dot, but may go back up', () => {
    expect(nextTip({ tip: 100, goal: 400, screenTop: -100 }, 0.05, true)).toBe(100);
    expect(nextTip({ tip: 400, goal: 380, screenTop: -100 }, 0.05, true)).toBeLessThan(400);
  });

  it('starts at the top of the screen when the reader is already further down', () => {
    expect(nextTip({ tip: 0, goal: 1600, screenTop: 1000 }, 0, false)).toBe(1000);
  });

  it('rests for less time when the reader is far ahead', () => {
    expect(restOnDot(50)).toBe(400);
    expect(restOnDot(500)).toBe(180);
  });
});
