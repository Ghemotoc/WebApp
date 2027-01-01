/** Tests for the page's rests while a long manuscript is cleaned (story S1-E3-32). */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { restingPoints } from './restingPoints';

describe('a rest between two chapters', () => {
  afterEach(() => vi.restoreAllMocks());

  /** Starts the clock, and lets it jump ahead. */
  function clock() {
    let now = 0;
    vi.spyOn(performance, 'now').mockImplementation(() => now);
    return (milliseconds: number) => {
      now += milliseconds;
    };
  }

  it('lets the page work only after a long stretch', async () => {
    const pass = clock();
    const rest = restingPoints(new AbortController().signal);
    let hasPageWorked = false;
    setTimeout(() => {
      hasPageWorked = true;
    });
    pass(10);
    await rest();
    expect(hasPageWorked).toBe(false);
    pass(60);
    await rest();
    expect(hasPageWorked).toBe(true);
  });

  it('stops the work once Cancel was pressed', async () => {
    const pass = clock();
    const controller = new AbortController();
    const rest = restingPoints(controller.signal);
    controller.abort();
    pass(60);
    await expect(rest()).rejects.toThrow();
  });
});
