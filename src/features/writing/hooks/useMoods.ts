/**
 * useMoods: the twelve moods a writer can tick, for the Moods field of the new story wizard and
 * story settings (MOODS-1).
 *
 * Who calls it: components/MoodPickerField.tsx. What it calls: api/moods.ts (the moods table).
 * The list is the same for everyone, so one cached copy serves every person.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchMoods, type Mood } from '../api/moods';

/** The list changes only by migration, so an hour is fresh enough. */
const moodsFreshMilliseconds = 60 * 60 * 1000;

/**
 * Loads the moods.
 *
 * @returns moods (empty while loading) and loadFailed
 */
export function useMoods() {
  const moods = useQuery<Mood[]>({
    queryKey: ['story-moods'],
    staleTime: moodsFreshMilliseconds,
    queryFn: async () => fetchMoods(await requireClient()),
  });
  return { moods: moods.data ?? [], loadFailed: moods.isError };
}
