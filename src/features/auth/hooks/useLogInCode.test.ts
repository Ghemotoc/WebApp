/**
 * Tests for useLogInCode (SOCIAL-2; Mac job DT, 12 Dec 2026).
 * Proves: the sixth digit sends the code at once, and pasting another full code over a wrong one
 * sends that one too, while the same six digits are not sent twice by themselves.
 * Who runs it: `npm test` (Vitest).
 */
import { act, renderHook, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { useLogInCode } from './useLogInCode';

const verifyLogInCode = vi.fn(async (_client: unknown, _email: string, code: string) =>
  code === '414794' ? { kind: 'logged_in' as const } : { kind: 'wrong_code' as const },
);

vi.mock('@/lib/supabase', () => ({ getSupabaseClient: async () => ({}) }));
vi.mock('../api/signIn', () => ({
  verifyLogInCode: (...args: [unknown, string, string]) => verifyLogInCode(...args),
  sendLogInCode: vi.fn(),
}));

describe('useLogInCode', () => {
  it('sends a new full code typed over a wrong one, but never the same code twice by itself', async () => {
    const { result } = renderHook(() =>
      useLogInCode({ email: 'reader@example.com', sentAt: Date.now(), onResent: () => undefined }),
    );
    act(() => result.current.changeCode('000000'));
    await waitFor(() => expect(result.current.isBusy).toBe(false));
    expect(verifyLogInCode).toHaveBeenCalledTimes(1);

    // The same six digits again: nothing new is sent.
    act(() => result.current.changeCode('000000'));
    expect(verifyLogInCode).toHaveBeenCalledTimes(1);

    // The right code pasted over the wrong one goes off at once.
    act(() => result.current.changeCode('414794'));
    await waitFor(() => expect(verifyLogInCode).toHaveBeenCalledTimes(2));
    expect(verifyLogInCode.mock.calls[1]?.[2]).toBe('414794');
  });
});
