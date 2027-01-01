/**
 * Tests for useAnswerOnPress (src/lib/useAnswerOnPress.ts): the card keeps what it shows until the
 * next answer is here.
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { expect, it } from 'vitest';

import { useAnswerOnPress } from './useAnswerOnPress';

/** The provider that every mutation needs. */
function Wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

it('keeps the last answer on screen until the next one is here', async () => {
  // Each press waits until the test lets its answer through.
  const waiting: ((answer: string) => void)[] = [];
  const ask = () => new Promise<string>((resolve) => waiting.push(resolve));
  const { result } = renderHook(() => useAnswerOnPress(ask), { wrapper: Wrapper });

  act(() => result.current.mutate(undefined));
  await waitFor(() => expect(waiting).toHaveLength(1));
  act(() => waiting[0]?.('Matei'));
  await waitFor(() => expect(result.current.data).toBe('Matei'));

  act(() => result.current.mutate(undefined));
  await waitFor(() => expect(waiting).toHaveLength(2));
  expect(result.current.data).toBe('Matei');
  act(() => waiting[1]?.('Ylva'));
  await waitFor(() => expect(result.current.data).toBe('Ylva'));
});
