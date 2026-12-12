/**
 * useJoinPromptPromotions, useSaveJoinPromptPromotion and useRemoveJoinPromptPromotion: the data
 * behind Staff › Website › Join prompt (board A19) and › Offer banner (board A10c, PLANS-1).
 *
 * Who calls them: components/staff/JoinPromptTab.tsx.
 * What they call: api/joinPromptAdmin.ts. After a change the staff list, the visitor's prompt
 * and the offer banner (PLANS-1) on this device are read again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchJoinPromptPromotions,
  removeJoinPromptPromotion,
  saveJoinPromptPromotion,
  type JoinPromptPromotionDraft,
} from '../api/joinPromptAdmin';

import { offerBannerKey } from './useOfferBanner';

/** The staff tab's query key. */
const promotionsKey = ['staff-join-prompt-promotions'] as const;

/**
 * Every line, live or not.
 *
 * @returns the query; data is the lines
 */
export function useJoinPromptPromotions() {
  return useQuery({
    queryKey: promotionsKey,
    retry: false,
    queryFn: async () => fetchJoinPromptPromotions(await requireClient()),
  });
}

/**
 * Reads the staff list and the prompt again after a change.
 *
 * @returns the function to call on success
 */
function useRefreshAfterChange() {
  const queryClient = useQueryClient();
  return async () => {
    await queryClient.invalidateQueries({ queryKey: promotionsKey });
    await queryClient.invalidateQueries({ queryKey: ['join-prompt'] });
    // PLANS-1: the same lines hold the offer banner above the top bar (board A10c).
    await queryClient.invalidateQueries({ queryKey: offerBannerKey });
  };
}

/**
 * Saves a new line or a change.
 *
 * @returns the mutation; its error is a JoinPromptChangeError
 */
export function useSaveJoinPromptPromotion() {
  const refresh = useRefreshAfterChange();
  return useMutation({
    mutationFn: async (draft: JoinPromptPromotionDraft) =>
      saveJoinPromptPromotion(await requireClient(), draft),
    onSuccess: refresh,
  });
}

/**
 * Takes a line off.
 *
 * @returns the mutation; its error is a JoinPromptChangeError
 */
export function useRemoveJoinPromptPromotion() {
  const refresh = useRefreshAfterChange();
  return useMutation({
    mutationFn: async (promotionId: string) =>
      removeJoinPromptPromotion(await requireClient(), promotionId),
    onSuccess: refresh,
  });
}
