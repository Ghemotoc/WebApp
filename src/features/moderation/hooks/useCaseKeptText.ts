/**
 * useCaseKeptText: the text of a case as it was when somebody reported it (story S1-E10-40).
 *
 * Who calls it: CasePage, which gives it to CaseKeptTextPanel and the decision form.
 * What it calls: api/caseKeptText.ts. A read of a private message is logged as a sensitive read, so
 * it is read once per visit and never refreshed in the background; a decision reads it again.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchCaseKeptText } from '../api/caseKeptText';

/**
 * Reads the texts once per case.
 *
 * @param caseId - the case's ID
 * @returns text (null until it is known, and while nothing is kept), and the two states
 */
export function useCaseKeptText(caseId: string) {
  const query = useQuery({
    queryKey: ['moderation', 'case-kept-text', caseId],
    retry: false,
    staleTime: Infinity,
    refetchOnWindowFocus: false,
    queryFn: async () => fetchCaseKeptText(await requireClient(), caseId),
  });
  return { text: query.data ?? null, isLoading: query.isPending, hasFailed: query.isError };
}

/** What the hook returns, for the components it is given to. */
export type CaseKeptTextState = ReturnType<typeof useCaseKeptText>;
