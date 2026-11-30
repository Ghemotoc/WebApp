/**
 * The order of the books ticked on "Make a series" (story PREMIUM-2a, board E39): ticking adds a
 * book at the end, unticking takes it out, Earlier and Later swap it with its neighbour.
 * Pure functions, so the dialog only keeps a list of story IDs.
 * Who calls it: SeriesStoryPicker and MakeSeriesForm. What it calls: nothing.
 */

/**
 * Ticks or unticks a story.
 *
 * @param chosenIds - the ticked stories, in order
 * @param storyId - the story pressed
 * @returns the new order: the story added at the end, or taken out
 */
export function toggleSeriesBook(chosenIds: string[], storyId: string): string[] {
  if (chosenIds.includes(storyId)) return chosenIds.filter((chosenId) => chosenId !== storyId);
  return [...chosenIds, storyId];
}

/**
 * Moves a ticked story one place earlier or later; at either end nothing changes.
 *
 * @param chosenIds - the ticked stories, in order
 * @param storyId - the story to move
 * @param direction - 'earlier' or 'later'
 * @returns the new order
 */
export function moveSeriesBook(
  chosenIds: string[],
  storyId: string,
  direction: 'earlier' | 'later',
): string[] {
  // Step 1: where the story is and where it would go.
  const from = chosenIds.indexOf(storyId);
  const to = direction === 'earlier' ? from - 1 : from + 1;
  // Step 2: not ticked, or already at that end: the order stays.
  if (from === -1 || to < 0 || to >= chosenIds.length) return chosenIds;
  // Step 3: swap the two.
  const moved = [...chosenIds];
  moved[from] = chosenIds[to] as string;
  moved[to] = storyId;
  return moved;
}
