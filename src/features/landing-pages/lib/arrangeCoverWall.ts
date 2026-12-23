/**
 * arrangeCoverWall: keeps covers of one colour apart on the About us hero's wall (ABOUT-5b;
 * Robert, 22 Dec 2026, 20:33 UTC: the covers should be varied, not look alike).
 *
 * The wall deals its stories into three columns in turn, so on the list a cover's neighbours are
 * the one before it (to its left) and the one three places back (above it). Each column drifts
 * for ever, so its last cover also meets its first.
 * Who calls it: components/about/CoverWall.tsx. What it calls: resolveCoverChoice(), the colour
 * every screen draws the cover in.
 */
import { resolveCoverChoice } from '@/components/covers/automaticCover';
import type { ListedStory } from '@/features/discovery/api/storyLists';

/** How many columns the wall has. */
export const wallColumnCount = 3;

/**
 * How many of a place's neighbours have a colour.
 *
 * @param placed - the colours placed so far, in order
 * @param total - how many places the wall has
 * @param colour - the colour to try in the next place
 * @returns 0 when no neighbour has it
 */
function sameColourNeighbours(placed: readonly string[], total: number, colour: string): number {
  const place = placed.length;
  const neighbours: (string | undefined)[] = [placed[place - wallColumnCount]];
  // The cover to the left, except in the first column.
  if (place % wallColumnCount !== 0) neighbours.push(placed[place - 1]);
  // The column's last cover drifts round to meet its first.
  if (place + wallColumnCount >= total) neighbours.push(placed[place % wallColumnCount]);
  return neighbours.filter((neighbour) => neighbour === colour).length;
}

/** One try at the wall: the stories in order, and how often one colour touches itself. */
interface WallTry {
  stories: ListedStory[];
  touches: number;
}

/**
 * Deals the stories once. For each place it takes the next story whose colour no neighbour has;
 * when every story left would touch its own colour, it takes the one that touches the fewest.
 *
 * @param stories - the stories, in the order to try them
 * @returns the wall and how many touches are left
 */
function dealWall(stories: readonly ListedStory[]): WallTry {
  const waiting = stories.map((story) => ({ story, colour: resolveCoverChoice(story).background }));
  const placedColours: string[] = [];
  const wall: WallTry = { stories: [], touches: 0 };
  while (waiting.length > 0) {
    // Step 1: how many neighbours each waiting story would match here.
    const matches = waiting.map(({ colour }) =>
      sameColourNeighbours(placedColours, stories.length, colour),
    );
    // Step 2: the first story with the fewest; the shuffle decides between equals.
    const fewest = Math.min(...matches);
    const [picked] = waiting.splice(matches.indexOf(fewest), 1);
    if (picked === undefined) break;
    wall.stories.push(picked.story);
    wall.touches += fewest;
    placedColours.push(picked.colour);
  }
  return wall;
}

/**
 * Orders the stories so that covers of one colour don't touch, keeping the shuffle otherwise.
 * One deal can run out of colours near its end, so it deals again starting from the next story
 * until no colour touches itself, and otherwise keeps the best wall it saw. With the 18 covers of
 * a real wall that is at most 18 quick deals.
 *
 * @param stories - the shuffled stories
 * @returns the same stories, in the wall's order
 */
export function arrangeCoverWall(stories: readonly ListedStory[]): ListedStory[] {
  let best = dealWall(stories);
  for (let start = 1; start < stories.length && best.touches > 0; start += 1) {
    const next = dealWall([...stories.slice(start), ...stories.slice(0, start)]);
    if (next.touches < best.touches) best = next;
  }
  return best.stories;
}
