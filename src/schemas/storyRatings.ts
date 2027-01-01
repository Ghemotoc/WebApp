/**
 * A story's rating and the reasons for it: the lists and the small rules around them, without zod
 * (S1-E3-06, S1-E3-15; a file of its own since S1-E1-29).
 *
 * Who uses it: the story lists, the filters and the story page, which load before any form, and
 * src/schemas/story.ts, which builds the forms' schemas on it and passes everything here on.
 */
import type { Database } from '@/lib/database.types';

/** The four ratings, youngest first (Q17; the database enum story_rating). */
export const storyRatings = ['all_ages', '13_plus', '16_plus', '18_plus'] as const;

/** A rating as stored. */
export type StoryRating = Database['public']['Enums']['story_rating'];

/**
 * The three ratings people see and pick (S1-E3-15; Robert, 3 Dec 2026): Everyone, Young Adult and
 * Adult. Everyone stands for two stored ratings, all_ages and 13_plus, because both are open to
 * every member and visitor (rating_allows()). A new choice of Everyone saves all_ages.
 */
export const ratingChoices = ['all_ages', '16_plus', '18_plus'] as const;

/**
 * Whether a stored rating is shown as Everyone (S1-E3-15).
 *
 * @param rating - the stored rating
 * @returns true for all_ages and 13_plus
 */
export function isForEveryone(rating: StoryRating): boolean {
  return rating === 'all_ages' || rating === '13_plus';
}

/**
 * The three choices for a field that already holds a rating (S1-E3-15). A story saved as 13_plus
 * keeps that value under the name Everyone until its writer picks again, so opening and saving
 * the form changes nothing.
 *
 * @param stored - the rating in the field now, or null while none is picked
 * @returns the ratings to offer, youngest first, never two that are both called Everyone
 */
export function ratingChoicesFor(stored: StoryRating | null): StoryRating[] {
  return ratingChoices.map((choice) =>
    choice === 'all_ages' && stored === '13_plus' ? '13_plus' : choice,
  );
}

/** The youngest reader each rating allows; the copy says "hidden from anyone under N". */
export const ratingMinimumAge: Record<StoryRating, number> = {
  all_ages: 0,
  '13_plus': 13,
  '16_plus': 16,
  '18_plus': 18,
};

/**
 * Why a story is 16+ or 18+ (SPONSORS-f; Robert, 2 Nov 2026), in the form's order. The database
 * enum story_rating_reason holds the same list.
 */
export const storyRatingReasons = [
  'sexual_content',
  'nudity',
  'graphic_violence',
  'strong_language',
  'drugs',
  'self_harm',
  'dark_themes',
] as const satisfies readonly Database['public']['Enums']['story_rating_reason'][];

/** One reason as stored. */
export type StoryRatingReason = Database['public']['Enums']['story_rating_reason'];
