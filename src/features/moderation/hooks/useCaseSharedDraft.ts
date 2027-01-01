/**
 * useCaseSharedDraft: the facts of a reported draft that first readers got (story S1-E3-24).
 *
 * Who calls it: CaseSharedDraftPanel on the case page. What it calls: api/caseSharedDraft.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchCaseSharedDraft } from '../api/caseSharedDraft';

/**
 * Reads the facts once per case.
 *
 * @param caseId - the case's ID
 * @returns the query: data is the facts, or null when the case isn't about a shared draft
 */
export function useCaseSharedDraft(caseId: string) {
  return useQuery({
    queryKey: ['moderation', 'case-shared-draft', caseId],
    retry: false,
    queryFn: async () => fetchCaseSharedDraft(await requireClient(), caseId),
  });
}
