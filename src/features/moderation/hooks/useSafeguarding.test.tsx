/**
 * Unit test for useSafeguarding: logging a referral ends as soon as it is saved, so the form is
 * empty before anybody can type the next one (S1-E10-18).
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const listReferrals = vi.hoisted(() => vi.fn());
const logReferral = vi.hoisted(() => vi.fn());

vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: () => ({}) }));
vi.mock('../api/safeguarding', () => ({
  buildEvidencePack: vi.fn(),
  fetchSupportContacts: () => Promise.resolve([]),
  listReferrals,
  logReferral,
  markSafeguarding: vi.fn(),
}));

import { useSafeguarding } from './useSafeguarding';

/** Gives the hook the query client it needs. */
function withQueries({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

describe('useSafeguarding', () => {
  beforeEach(() => vi.clearAllMocks());

  it('ends logging a referral without waiting for the new list', async () => {
    // The first list comes at once, the one after the referral never does.
    listReferrals.mockResolvedValueOnce([]).mockReturnValue(new Promise(() => undefined));
    logReferral.mockResolvedValue(undefined);
    const { result } = renderHook(() => useSafeguarding('case-1', true), { wrapper: withQueries });
    await waitFor(() => expect(listReferrals).toHaveBeenCalledTimes(1));
    const referral = { authorityName: 'Police', authorityReference: '', note: '' };
    await act(() => result.current.refer({ ...referral, isPoliceReport: true }));
    await waitFor(() => expect(listReferrals).toHaveBeenCalledTimes(2));
    expect(logReferral).toHaveBeenCalledOnce();
  });
});
