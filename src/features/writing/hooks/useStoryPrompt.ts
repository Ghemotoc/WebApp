/**
 * useStoryPrompt: the prompt of the writer's own story, and taking its tag off (S1-E11-105).
 *
 * Who calls it: StoryPromptField. What it calls: api/storyPrompt.ts.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchStoryPrompt, leaveStoryPrompt } from '../api/storyPrompt';

/**
 * Follows the prompt of one story.
 *
 * @param storySlug - the writer's story
 * @returns prompt (null while loading or without one) and takeOff, the mutation
 */
export function useStoryPrompt(storySlug: string) {
  const queryClient = useQueryClient();
  const queryKey = ['story-prompt', storySlug];
  const { data = null } = useQuery({
    queryKey,
    queryFn: async () => fetchStoryPrompt(await requireClient(), storySlug),
  });
  const takeOff = useMutation({
    mutationFn: async () => leaveStoryPrompt(await requireClient(), storySlug),
    // The story page, the hub's row and its number of writers all change, so everything kept is
    // read again when it is next shown.
    onSuccess: async () => queryClient.invalidateQueries(),
  });
  return { prompt: data, takeOff };
}
