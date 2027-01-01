/**
 * useHubPrompts: the writing prompts that have started, in the page's language (bundle GAPS-12c;
 * languages and the campaign prompt: S1-E11-104).
 *
 * Who calls it: HubPrompt, HubCampaignPrompt, PromptNote, HomeHubCard and TogetherPrompt. What it calls: api/hubPrompts.ts, and useSession so a
 * visitor who isn't signed in never asks the database.
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchHubPrompts, type HubPrompt } from '../api/hubPrompts';

/** The cache key, shared so a new story made from a prompt can refresh the count. */
export const hubPromptsKey = ['hub-prompts'];

/** What the hook answers. */
export interface HubPromptsState {
  /** The weekly prompts, newest first; empty while loading, signed out or when there are none. */
  prompts: HubPrompt[];
  /** The campaign prompt that runs today or that a link asks for, or null. */
  campaign: HubPrompt | null;
  /** The prompt of the library that a link asks for, or null (S1-E11-129). */
  fromLibrary: HubPrompt | null;
  loadFailed: boolean;
}

/**
 * Follows the started prompts.
 *
 * @param linkedPromptId - the prompt a link asks for (S1-E11-105), also when it is an older one;
 *   left out, only the prompts every hub shows
 * @returns the weekly prompts, the campaign prompt, the library's prompt and whether the read failed
 */
export function useHubPrompts(linkedPromptId: string | null = null): HubPromptsState {
  const { userId } = useSession();
  const { i18n } = useTranslation();
  const { language } = i18n;
  const { data = [], isError } = useQuery<HubPrompt[]>({
    // Each language is its own answer, so switching the language asks again.
    queryKey: [...hubPromptsKey, language, linkedPromptId],
    enabled: userId !== null,
    queryFn: async () => fetchHubPrompts(await requireClient(), language, linkedPromptId),
  });
  const campaigns = data.filter((prompt) => prompt.kind === 'campaign');
  return {
    prompts: data.filter((prompt) => prompt.kind === 'weekly'),
    // A link to a campaign that is over wins over the one that runs today.
    campaign:
      campaigns.find((prompt) => prompt.promptId === linkedPromptId) ?? campaigns[0] ?? null,
    fromLibrary: data.find((prompt) => prompt.kind === 'library') ?? null,
    loadFailed: isError,
  };
}
