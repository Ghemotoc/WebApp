/**
 * "Restore this version" hands the editor what the draft holds afterwards: the words and, in a
 * recipe or a how-to guide, the boxes (S1-E3-18).
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { ChapterHistoryState } from './useChapterHistory';
import { useHistoryRestore } from './useHistoryRestore';

const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({ rpc }) }));

const applyRestored = vi.fn();
const onRestored = vi.fn();

/** The version picked in History, as the list and its row gave it. */
const version = {
  id: 'version-1',
  createdAt: '2026-12-23T10:00:00Z',
  reason: 'autosave' as const,
  wordCount: 2,
};
const history = {
  chosenText: {
    id: version.id,
    title: 'Supa',
    body: 'Cu poza veche.',
    layoutFields: { ingredients: [{ item: 'Cartofi' }], picture: { id: 'x', alt: 'Supa' } },
  },
} as unknown as ChapterHistoryState;

/** Runs the hook with everything on screen already saved, at draft version 7. */
function renderRestore() {
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>
  );
  return renderHook(
    () =>
      useHistoryRestore({
        history,
        saveFirst: async () => true,
        readVersion: () => 7,
        applyRestored,
        onRestored,
      }),
    { wrapper },
  );
}

describe('useHistoryRestore', () => {
  beforeEach(() => {
    rpc.mockReset();
    applyRestored.mockClear();
    onRestored.mockClear();
  });

  it('shows the words and the boxes the draft holds now, without a photo deleted since', async () => {
    const boxes = { ingredients: [{ item: 'Cartofi' }] };
    rpc.mockResolvedValue({
      data: {
        status: 'saved',
        version: 8,
        saved_at: '2026-12-23T11:00:00Z',
        word_count: 1,
        body: 'Fără poză.',
        layout_fields: boxes,
      },
      error: null,
    });
    const { result } = renderRestore();
    await act(async () => result.current.restore(version));
    expect(applyRestored).toHaveBeenCalledWith({
      title: 'Supa',
      body: 'Fără poză.',
      version: 8,
      wordCount: 1,
      layoutFields: boxes,
    });
    expect(onRestored).toHaveBeenCalledWith(version);
  });

  it('changes nothing on screen when the version has no boxes', async () => {
    rpc.mockResolvedValue({ data: { status: 'no_boxes' }, error: null });
    const { result } = renderRestore();
    await act(async () => result.current.restore(version));
    expect(applyRestored).not.toHaveBeenCalled();
    expect(onRestored).not.toHaveBeenCalled();
    expect(result.current.problem).toBe('noBoxes');
  });

  it('says it failed on an answer it doesn’t know', async () => {
    rpc.mockResolvedValue({ data: { status: 'saved', version: 8 }, error: null });
    const { result } = renderRestore();
    await act(async () => result.current.restore(version));
    expect(applyRestored).not.toHaveBeenCalled();
    expect(result.current.problem).toBe('failed');
  });
});
