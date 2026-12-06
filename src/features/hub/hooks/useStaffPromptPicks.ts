/**
 * useStaffPromptPicks: Staff › Hub › Prompt picks for one prompt: the switch, the current picks,
 * the suggestions and the two changes (NEWLOOK-3c; Robert, 5 Dec 2026, 17:05 UTC).
 * Who calls it: PromptPicksSection.
 * What it calls next: fetchStaffPromptPicks(), savePromptPicks() and setPromptPicksShown().
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchStaffPromptPicks,
  savePromptPicks,
  setPromptPicksShown,
  type PromptPicksChange,
} from '../api/hubPromptPicks';
import { hubStaffFailureOf } from '../api/hubStaffErrors';

import { hubPromptPicksKey } from './useHubPromptPicks';

/**
 * Reads and changes one prompt's picks.
 *
 * @param promptId - the prompt staff picked in the drop-down, or null before one is picked
 * @returns the query, the two mutations and the failure to show, if any
 */
export function useStaffPromptPicks(promptId: string | null) {
  const queryClient = useQueryClient();
  const stateKey = ['staff-hub', 'prompt-picks', promptId];
  const state = useQuery({
    queryKey: stateKey,
    enabled: promptId !== null,
    retry: false,
    queryFn: async () => fetchStaffPromptPicks(await requireClient(), promptId ?? ''),
  });
  // After a change, both the staff view and every member's hub section read again.
  const refresh = async () => {
    await queryClient.invalidateQueries({ queryKey: stateKey });
    await queryClient.invalidateQueries({ queryKey: hubPromptPicksKey });
  };
  const save = useMutation({
    mutationFn: async (change: PromptPicksChange) => savePromptPicks(await requireClient(), change),
    onSuccess: refresh,
  });
  const switchShown = useMutation({
    mutationFn: async (turnOn: boolean) => setPromptPicksShown(await requireClient(), turnOn),
    onSuccess: refresh,
  });
  return {
    state,
    save,
    switchShown,
    isChanging: save.isPending || switchShown.isPending,
    changeFailure: hubStaffFailureOf(save.error ?? switchShown.error),
  };
}
