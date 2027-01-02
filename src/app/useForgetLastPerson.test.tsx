/**
 * Tests for useForgetLastPerson: nothing of the last person is left for the next one.
 */
import { QueryClient, QueryClientProvider, useQuery } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, expect, test, vi } from 'vitest';

import { addRecentSearch, readRecentSearches } from '@/features/search/lib/recentSearches';
import { oneTimeStep } from '@/lib/one-time-step';

import { useForgetLastPerson } from './useForgetLastPerson';

/** Who is logged in now; each test changes it and draws again. */
const session = vi.hoisted(() => ({ userId: null as string | null, isKnown: true }));
vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: () => ({ ...session }) }));

/** The cache with one answer that has no user ID in its key. */
function cacheWithTickets(): QueryClient {
  const queryClient = new QueryClient();
  queryClient.setQueryData(['my-support-tickets'], ['A question from the first person']);
  return queryClient;
}

/** Follows the changes from one person to the next. */
function follow(queryClient: QueryClient, people: (string | null)[]) {
  session.userId = people[0] ?? null;
  const { rerender } = renderHook(() => useForgetLastPerson(queryClient));
  for (const person of people.slice(1)) {
    session.userId = person;
    rerender();
  }
}

beforeEach(() => {
  window.localStorage.clear();
  addRecentSearch('a private word');
});

test('after log-out the answers and the recent searches of that person are gone', () => {
  const queryClient = cacheWithTickets();
  follow(queryClient, ['first', null]);
  expect(queryClient.getQueryData(['my-support-tickets'])).toBeUndefined();
  expect(readRecentSearches()).toEqual([]);
});

test('they are gone too when another person takes over without a log-out in between', () => {
  const queryClient = cacheWithTickets();
  follow(queryClient, ['first', 'second']);
  expect(queryClient.getQueryData(['my-support-tickets'])).toBeUndefined();
});

test('a visitor who logs in, and a person who stays, keep everything', () => {
  const queryClient = cacheWithTickets();
  follow(queryClient, [null, 'first', 'first']);
  expect(queryClient.getQueryData(['my-support-tickets'])).toHaveLength(1);
  expect(readRecentSearches()).toEqual(['a private word']);
});

test('a page on screen asks again, and a step that works only once is not done twice', async () => {
  const queryClient = new QueryClient();
  const readList = vi.fn(async () => Promise.resolve('a list'));
  const openLink = vi.fn(async () => Promise.resolve('the link works'));
  session.userId = 'first';
  const { result, rerender } = renderHook(
    () => {
      useForgetLastPerson(queryClient);
      useQuery({ queryKey: ['list'], queryFn: readList });
      return useQuery({ queryKey: ['link'], queryFn: openLink, meta: oneTimeStep });
    },
    {
      wrapper: ({ children }) => (
        <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
      ),
    },
  );
  await waitFor(() => expect(result.current.data).toBe('the link works'));
  session.userId = null;
  rerender();
  await waitFor(() => expect(readList).toHaveBeenCalledTimes(2));
  expect(openLink).toHaveBeenCalledTimes(1);
  expect(result.current.data).toBe('the link works');
});
