/**
 * The two choices after a chapter changed on another device: the version the writer doesn't pick
 * goes in History first, and nothing is applied when History can't keep it (S1-E3-16).
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { MyChapter } from '../api/chapters';

import { useConflictChoices } from './useConflictChoices';

const rpc = vi.fn();
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({ rpc }) }));

const keepMine = vi.fn(async () => undefined);
const replaceText = vi.fn();

/** The other device's version, as the compare dialog reads it. */
const otherVersion = {
  draftTitle: 'Capitolul unu',
  draftBody: 'De pe laptop.',
  wordCount: 3,
  draftVersion: 6,
  draftLayoutFields: { servings: 4 },
} as unknown as MyChapter;

/** Runs the hook in a conflict, with this device's words unsaved. */
function renderChoices() {
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>
  );
  return renderHook(
    () =>
      useConflictChoices({
        chapterCode: 'abcdefgh',
        saveState: { kind: 'conflict', serverVersion: 5 },
        readDraft: () => ({
          title: 'Capitolul unu',
          body: 'De pe telefon.',
          layoutFields: { ingredients: [{ item: 'Linte' }] },
        }),
        keepMine,
        replaceText,
      }),
    { wrapper },
  );
}

describe('useConflictChoices', () => {
  beforeEach(() => {
    rpc.mockReset().mockResolvedValue({ data: { status: 'kept' }, error: null });
    keepMine.mockClear();
    replaceText.mockClear();
  });

  it("keeps the server's draft in History, then saves this device's text", async () => {
    const { result } = renderChoices();
    await act(async () => result.current.keepMine());
    expect(rpc).toHaveBeenCalledWith('keep_unpicked_chapter_version', {
      chapter_code: 'abcdefgh',
    });
    expect(keepMine).toHaveBeenCalledWith(5);
    expect(rpc.mock.invocationCallOrder[0]).toBeLessThan(keepMine.mock.invocationCallOrder[0] ?? 0);
  });

  it("keeps this device's text in History before the other one replaces it", async () => {
    const { result } = renderChoices();
    act(() => result.current.openCompare());
    await act(async () => result.current.keepOther(otherVersion));
    expect(rpc).toHaveBeenCalledWith('keep_unpicked_chapter_version', {
      chapter_code: 'abcdefgh',
      unpicked_title: 'Capitolul unu',
      unpicked_body: 'De pe telefon.',
      unpicked_fields: { ingredients: [{ item: 'Linte' }] },
    });
    expect(replaceText).toHaveBeenCalledWith({
      title: 'Capitolul unu',
      body: 'De pe laptop.',
      wordCount: 3,
      version: 6,
      layoutFields: { servings: 4 },
    });
    expect(result.current.isComparing).toBe(false);
  });

  it.each(['already_kept', 'nothing_to_keep'])(
    'applies the pick when History answers %s',
    async (status) => {
      rpc.mockResolvedValue({ data: { status }, error: null });
      const { result } = renderChoices();
      await act(async () => result.current.keepOther(otherVersion));
      expect(replaceText).toHaveBeenCalledOnce();
    },
  );

  it.each([
    ['the database refuses', { data: null, error: { message: 'broken on purpose' } }],
    ['the account can’t write', { data: { status: 'not_active' }, error: null }],
  ])('changes nothing and says so when %s', async (_reason, answer) => {
    rpc.mockResolvedValue(answer);
    const { result } = renderChoices();
    act(() => result.current.openCompare());
    await act(async () => result.current.keepOther(otherVersion));
    await act(async () => result.current.keepMine());
    expect(replaceText).not.toHaveBeenCalled();
    expect(keepMine).not.toHaveBeenCalled();
    expect(result.current.hasKeepFailed).toBe(true);
    expect(result.current.isComparing).toBe(true);
    expect(result.current.isPicking).toBe(false);
  });

  it('runs one pick at a time', async () => {
    let answer: (value: unknown) => void = () => undefined;
    rpc.mockReturnValue(new Promise((resolve) => (answer = resolve)));
    const { result } = renderChoices();
    await act(async () => result.current.keepMine());
    expect(result.current.isPicking).toBe(true);
    await act(async () => result.current.keepOther(otherVersion));
    await act(async () => answer({ data: { status: 'kept' }, error: null }));
    expect(rpc).toHaveBeenCalledOnce();
    expect(replaceText).not.toHaveBeenCalled();
  });
});
