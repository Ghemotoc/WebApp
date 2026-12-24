/**
 * useCaseTranslation: whether a case can be translated, one translation on request, a note that it was
 * read in Firefox (S1-E18-22), and whether a ban waits for a second yes (story S1-E18-04, part 2).
 *
 * Who calls it: CasePage, which gives it to CaseTranslationPanel and BanHoldNotice.
 * What it calls: api/caseTranslation.ts. Nothing is translated until the moderator presses the button,
 * and a translation lives only in this page's memory: a reload loses it.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { TranslateCaseFailure } from '@/schemas/translateCase';

import {
  fetchCaseTranslation,
  markCaseReadInFirefox,
  translateCase,
  type TranslationOutcome,
} from '../api/caseTranslation';

/**
 * Why the last press gave no translation.
 *
 * @param outcome - what translateCase() answered, or null
 * @param hasThrown - an error on the way, which reads as a service that is down
 * @returns the reason, or null
 */
function failureOf(
  outcome: TranslationOutcome | null,
  hasThrown: boolean,
): TranslateCaseFailure | null {
  if (hasThrown) return 'unavailable';
  return outcome !== null && 'failure' in outcome ? outcome.failure : null;
}

/**
 * Follows the translation of one case.
 *
 * @param caseId - the case's ID
 * @returns the state (null until it is known), translate() with what it answered, and markReadInFirefox()
 */
export function useCaseTranslation(caseId: string) {
  const queryClient = useQueryClient();
  // The key starts with 'moderation', so a decision refreshes it with the case (useCase).
  const queryKey = ['moderation', 'case-translation', caseId];
  const state = useQuery({
    queryKey,
    retry: false,
    queryFn: async () => fetchCaseTranslation(await requireClient(), caseId),
  });
  const translate = useMutation({
    mutationFn: async () => translateCase(await requireClient(), caseId),
    onSuccess: () => queryClient.invalidateQueries({ queryKey }),
  });
  const markFirefox = useMutation({
    mutationFn: async () => markCaseReadInFirefox(await requireClient(), caseId),
    onSuccess: () => queryClient.invalidateQueries({ queryKey }),
  });
  const outcome = translate.data ?? null;
  return {
    state: state.data ?? null,
    hasStateFailed: state.isError,
    translate: () => translate.mutate(),
    isTranslating: translate.isPending,
    markReadInFirefox: () => markFirefox.mutate(),
    isMarkingFirefox: markFirefox.isPending,
    hasMarkingFailed: markFirefox.isError,
    texts: outcome !== null && 'texts' in outcome ? outcome.texts : null,
    failure: failureOf(outcome, translate.isError),
  };
}

/** What the hook returns, for the components it is given to. */
export type CaseTranslation = ReturnType<typeof useCaseTranslation>;
