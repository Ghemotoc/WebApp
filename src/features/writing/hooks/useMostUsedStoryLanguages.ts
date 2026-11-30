/**
 * useMostUsedStoryLanguages: the 10 languages stories are most often written in, which the
 * language field offers before anything is typed (bundle RTL-2).
 *
 * Who calls it: components/LanguagePicker.tsx. What it calls: api/mostUsedLanguages.ts. The
 * answer is the same for everyone, so it is cached under one key; while it loads, or when the
 * read fails, the field simply offers nothing until the writer types.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchMostUsedStoryLanguages } from '../api/mostUsedLanguages';

/** New stories change the order slowly, so an hour is fresh enough. */
const mostUsedFreshMilliseconds = 60 * 60 * 1000;

/**
 * Loads the most used story languages.
 *
 * @returns language codes, most used first (empty while loading or when the read failed)
 */
export function useMostUsedStoryLanguages(): string[] {
  const mostUsed = useQuery<string[]>({
    queryKey: ['most-used-story-languages'],
    staleTime: mostUsedFreshMilliseconds,
    queryFn: async () => fetchMostUsedStoryLanguages(await requireClient()),
  });
  return mostUsed.data ?? [];
}
