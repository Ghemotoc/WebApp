/**
 * Tests for the title limit line (TITLES-1; Robert, 11 Dec 2026: titles up to 200 characters, no
 * counter, a line only once the field is full).
 */
import { render, renderHook, screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { isAtTitleLimit, useTitleLimitHint } from './titleLimit';
import { TitleLimitLine } from './TitleLimitLine';

/** Gives a hook the English interface, as the app's providers would. */
function English({ children }: { children: ReactNode }) {
  return <I18nextProvider i18n={createI18n('en')}>{children}</I18nextProvider>;
}

describe('the title limit', () => {
  it('is reached at exactly the limit, not one character before', () => {
    expect(isAtTitleLimit('a'.repeat(199), 200)).toBe(false);
    expect(isAtTitleLimit('a'.repeat(200), 200)).toBe(true);
  });

  it('gives a TextInput no hint before the limit and the line at it', () => {
    const shorter = renderHook(() => useTitleLimitHint('a'.repeat(199), 200), { wrapper: English });
    expect(shorter.result.current).toBeUndefined();
    const full = renderHook(() => useTitleLimitHint('a'.repeat(200), 200), { wrapper: English });
    expect(full.result.current).toBe('Titles can be up to 200 characters.');
  });

  it('keeps an empty live region before the limit and says the line at it', () => {
    const { rerender } = render(<TitleLimitLine id="limit" value="Short" maximum={200} />, {
      wrapper: English,
    });
    const region = document.getElementById('limit');
    expect(region).toHaveAttribute('aria-live', 'polite');
    expect(region).toBeEmptyDOMElement();
    rerender(<TitleLimitLine id="limit" value={'a'.repeat(200)} maximum={200} />);
    expect(screen.getByText('Titles can be up to 200 characters.')).toBeInTheDocument();
  });
});
