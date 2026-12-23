/**
 * Tests for the order of the covers on the About us hero's wall (ABOUT-5b).
 * Proves: covers of one colour don't touch when that can be avoided, no story is lost or
 * repeated, and a wall of one colour still fills.
 */
import { describe, expect, it } from 'vitest';

import type { CoverColourKey } from '@/components/covers/coverDesigns';
import type { ListedStory } from '@/features/discovery/api/storyLists';

import { arrangeCoverWall, wallColumnCount } from './arrangeCoverWall';

/**
 * A story whose writer picked a plain cover colour.
 *
 * @param id - the story's ID and slug
 * @param colour - the cover's colour
 * @returns the story, with only what the wall's order reads
 */
function storyIn(id: string, colour: CoverColourKey): ListedStory {
  return {
    id,
    slug: id,
    coverKind: 'drawn',
    drawnCover: { design: colour, background: colour, accent: 'ink' },
  } as unknown as ListedStory;
}

/** Eighteen stories, the colours one after the other, so a plain deal would line them up. */
const eighteen = (['raspberry', 'sky', 'pink', 'yellow', 'green', 'violet'] as const).flatMap(
  (colour) => Array.from({ length: 3 }, (_, number) => storyIn(`${colour}-${number}`, colour)),
);

/** The colour at a place on the arranged wall. */
const colourAt = (wall: ListedStory[], place: number) => wall[place]?.drawnCover?.background;

describe('arrangeCoverWall', () => {
  it('keeps covers of one colour from touching, beside or above each other', () => {
    const wall = arrangeCoverWall(eighteen);
    wall.forEach((_, place) => {
      if (place % wallColumnCount !== 0) {
        expect(colourAt(wall, place)).not.toBe(colourAt(wall, place - 1));
      }
      if (place >= wallColumnCount) {
        expect(colourAt(wall, place)).not.toBe(colourAt(wall, place - wallColumnCount));
      }
    });
  });

  it('keeps every story once', () => {
    const slugs = arrangeCoverWall(eighteen).map((story) => story.slug);
    expect([...slugs].sort()).toEqual(eighteen.map((story) => story.slug).sort());
  });

  it('still fills the wall when every cover has one colour, and copes with no covers', () => {
    const sameColour = [1, 2, 3, 4].map((number) => storyIn(`sky-${number}`, 'sky'));
    expect(arrangeCoverWall(sameColour)).toEqual(sameColour);
    expect(arrangeCoverWall([])).toEqual([]);
  });
});
