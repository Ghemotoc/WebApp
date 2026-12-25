/**
 * Tests for useUnsavedWarning (story S1-E3-22): the browser is asked only while something would
 * be lost.
 */
import { renderHook } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { useUnsavedWarning } from './useUnsavedWarning';

/** True when closing the page now would ask first. */
function asksBeforeLeaving(): boolean {
  const leaving = new Event('beforeunload', { cancelable: true });
  window.dispatchEvent(leaving);
  return leaving.defaultPrevented;
}

describe('useUnsavedWarning', () => {
  it('asks while there is something unsaved, and stops once it is saved', () => {
    const { rerender, unmount } = renderHook(({ isDirty }) => useUnsavedWarning(isDirty), {
      initialProps: { isDirty: false },
    });
    expect(asksBeforeLeaving()).toBe(false);
    rerender({ isDirty: true });
    expect(asksBeforeLeaving()).toBe(true);
    rerender({ isDirty: false });
    expect(asksBeforeLeaving()).toBe(false);
    rerender({ isDirty: true });
    unmount();
    expect(asksBeforeLeaving()).toBe(false);
  });
});
