/**
 * Tests for useAutosaveField's words after a save that failed (story S1-E17-36).
 */
import { act, renderHook } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { AtlasChangeError } from '../api/checkedAnswer';

import { autosaveDelayMilliseconds, useAutosaveField } from './useAutosaveField';

/** Types a text into a field whose save throws, waits for the save and gives the status. */
async function statusAfter(error: Error): Promise<string> {
  const save = vi.fn().mockRejectedValue(error);
  const { result } = renderHook(() => useAutosaveField({ savedValue: '', save }));
  act(() => result.current.change('A <b>bold</b> word'));
  await act(() => vi.advanceTimersByTimeAsync(autosaveDelayMilliseconds));
  return result.current.status;
}

describe('useAutosaveField', () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });
  afterEach(() => {
    vi.useRealTimers();
  });

  it('a text with an HTML tag is refused, because trying again can not help', async () => {
    expect(await statusAfter(new AtlasChangeError('refused', 'html'))).toBe('refused');
  });

  it('a lost connection is a failure the next change tries again', async () => {
    expect(await statusAfter(new Error('offline'))).toBe('failed');
  });
});
