/**
 * useMyAgeBand: the signed-in member's own age group, for screens that offer some choices only
 * from an age (ADULT-18a, SHELF-18; read by the rating picker since bundle ADMIN-2, part e1).
 *
 * The screen only hides what the database would refuse: every rule is checked there again.
 * Who calls it: useRatingsIMayGive (features/writing) and ReadingListOwnerTools
 * (features/library). What it calls: age_band() for the signed-in member.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from './useMyNames';

/** The four age groups age_band() answers when it knows the age. */
const knownAgeBands = ['under_13', '13_to_15', '16_to_17', '18_plus'] as const;
export type AgeBand = (typeof knownAgeBands)[number];

/**
 * Follows the member's age group.
 *
 * @returns the age group, or null while it loads, when it can't be read and when no age is known
 *   (so a caller treats all three as "not known to be 18")
 */
export function useMyAgeBand(): AgeBand | null {
  const ageBand = useQuery({
    queryKey: ['my-age-band'],
    staleTime: 60 * 60 * 1000,
    retry: false,
    queryFn: async () => {
      const { data, error } = await (await requireClient()).rpc('age_band');
      if (error !== null) throw new Error(`Could not read your age group: ${error.message}`);
      return data;
    },
  });
  return knownAgeBands.find((band) => band === ageBand.data) ?? null;
}
