/**
 * useRatingsIMayGive: which ratings the writer may give a story, by their age (bundle ADMIN-2,
 * part e1; Robert, 2 Nov 2026, 08:50; ADULT-18a).
 *
 * A writer under 16 may rate a story Everyone (all_ages or 13_plus) only, and Adult (18_plus) is only for writers of
 * 18 and over (Robert, 22 Dec 2026, 23:36 UTC). Until the age is known, Adult isn't offered. The
 * database refuses anything higher whatever the screen shows (writer_may_give_rating()); this
 * only keeps the choices honest.
 * Who calls it: StoryLabelsSection and PoemPanel. What it calls: useMyAgeBand.
 */
import { useMyAgeBand } from '@/features/account/hooks/useMyAgeBand';
import { storyRatings, type StoryRating } from '@/schemas/storyRatings';

/** The ratings a writer under 16 may give. */
const ratingsUnderSixteen: readonly StoryRating[] = ['all_ages', '13_plus'];
/** The ratings a writer of 16 or 17 may give, and anyone whose age isn't known. */
const ratingsUnderEighteen: readonly StoryRating[] = ['all_ages', '13_plus', '16_plus'];

/** What the writer may pick, and which age limit to explain (null for none, or not known). */
export interface RatingsIMayGive {
  ratings: readonly StoryRating[];
  limit: 'under_16' | 'under_18' | null;
}

/**
 * Follows the writer's age group.
 *
 * @returns ratings, the ones the writer may pick, and limit, the age limit the screen explains
 */
export function useRatingsIMayGive(): RatingsIMayGive {
  const ageBand = useMyAgeBand();
  if (ageBand === '18_plus') return { ratings: storyRatings, limit: null };
  if (ageBand === 'under_13' || ageBand === '13_to_15') {
    return { ratings: ratingsUnderSixteen, limit: 'under_16' };
  }
  return { ratings: ratingsUnderEighteen, limit: ageBand === null ? null : 'under_18' };
}
