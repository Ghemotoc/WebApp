/**
 * leftOutLabels: switching one "Leave out" label on or off (user story 1.5, board A05-ReadList).
 *
 * Who calls it: StoryListReaderChoices, when a chip is pressed.
 * What it calls next: nothing; the new list goes into the list's request and its address.
 */
import { storyRatingReasons, type StoryRatingReason } from '@/schemas/storyRatings';

/**
 * The labels with one switched on or off, kept in the form's order.
 *
 * @param current - the labels left out now
 * @param reason - the chip pressed
 * @param isPressed - whether it is now pressed
 * @returns the new list
 */
export function toggledLabels(
  current: readonly StoryRatingReason[],
  reason: StoryRatingReason,
  isPressed: boolean,
): StoryRatingReason[] {
  return storyRatingReasons.filter((label) =>
    label === reason ? isPressed : current.includes(label),
  );
}
