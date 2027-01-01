/**
 * moodChoices: what pressing a mood chip does to the story's moods (MOODS-1): untick it, or tick
 * it while fewer than two are ticked.
 *
 * Who calls it: components/MoodPickerField.tsx; src/schemas/story.ts takes the limit from here, so
 * the story lists that read moods don't load the form's schemas (S1-E1-29). What it calls: nothing.
 */

/** At most this many moods per story (MOODS-1; stories_mood_slugs_are_keys). */
export const MAXIMUM_STORY_MOODS = 2;

/**
 * The list after a chip is pressed: untick it, or tick it while there is room.
 *
 * @param moodSlugs - the ticked moods
 * @param slug - the mood pressed
 * @returns the new list, or null when it is full and the press asks for a third
 */
export function toggledMoods(moodSlugs: string[], slug: string): string[] | null {
  if (moodSlugs.includes(slug)) return moodSlugs.filter((ticked) => ticked !== slug);
  if (moodSlugs.length >= MAXIMUM_STORY_MOODS) return null;
  return [...moodSlugs, slug];
}
