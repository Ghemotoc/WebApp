/**
 * Tests for the language of an email to a parent or a guardian (story S1-E18-01).
 * What they call: useEmailLanguage() from ./useEmailLanguage, with the open languages set by hand.
 */
import { act, renderHook } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { useEmailLanguage } from './useEmailLanguage';

vi.mock('./useLanguageOptions', () => ({
  useLanguageOptions: () => [
    { value: 'en', label: 'English' },
    { value: 'ro', label: 'Română' },
    { value: 'sv', label: 'Svenska' },
  ],
}));

describe('the language of an email', () => {
  it('starts with the given language and changes to another open one', () => {
    const { result } = renderHook(() => useEmailLanguage('ro'));
    expect(result.current.language).toBe('ro');

    act(() => result.current.pickLanguage('sv'));

    expect(result.current.language).toBe('sv');
  });

  it('is English when the first language isn’t open', () => {
    const { result } = renderHook(() => useEmailLanguage('de'));

    expect(result.current.language).toBe('en');
  });
});
