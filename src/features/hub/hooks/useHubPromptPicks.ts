/**
 * useHubPromptPicks: the Prompt picks a member sees on the Writers' hub (NEWLOOK-3c, board A03).
 * Who calls it: HubPromptPicks and HubPrompt (whose line names the section only while it shows).
 * What it calls next: fetchHubPromptPicks() → hub_prompt_picks().
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchHubPromptPicks, type HubPromptPicks } from '../api/hubPromptPicks';

/** The cache key's start, so Staff › Hub can refresh it after a change. */
export const hubPromptPicksKey = ['hub-prompt-picks'];

/**
 * Reads the picks for the signed-in member.
 *
 * @returns the picks (null while loading, hidden or switched off) and whether the read failed
 */
export function useHubPromptPicks(): { picks: HubPromptPicks | null; loadFailed: boolean } {
  const { userId } = useSession();
  // One cache entry per person: ratings and blocks make the answer differ.
  const picks = useQuery<HubPromptPicks | null>({
    queryKey: [...hubPromptPicksKey, userId],
    enabled: userId !== null,
    queryFn: async () => fetchHubPromptPicks(await requireClient()),
  });
  return { picks: picks.data ?? null, loadFailed: picks.isError };
}
