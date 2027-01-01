/**
 * Tests for the layout of the relationship map (story S1-E17-39): with the real cast of Hamlet no
 * lines cross, and the same cast always gives the same map.
 */
import { describe, expect, it } from 'vitest';

import hamletAtlas from '../../../../content/classics/atlases/en-hamlet.json';
import type { CharacterRelationship, StoryCharacter } from '../api/characters';

import { layoutCast, type LayoutOrder } from './castLayout';
import { countFaults } from './castLayoutEnergy';
import { castMapOf, layoutOrderOf, splitMapCast } from './castMap';

/** Hamlet's cast as the map's order for one width. */
function hamletOrder(width: number): LayoutOrder {
  const relationships = hamletAtlas.relationships.map((tie, index) => ({
    id: String(index),
    fromId: tie.from,
    toId: tie.to,
    kind: tie.kind,
  })) as unknown as CharacterRelationship[];
  const { onMap } = splitMapCast(
    hamletAtlas.characters.map((character) => character.name),
    relationships,
  );
  const people = hamletAtlas.characters
    .filter((character) => onMap.includes(character.name))
    .map((character) => ({ ...character, id: character.name })) as unknown as StoryCharacter[];
  return layoutOrderOf(castMapOf(people, relationships, width), width);
}

describe('layoutCast', () => {
  it.each([862, 340])('draws Hamlet %d px wide without a crossing line', (width) => {
    const order = hamletOrder(width);
    const layout = layoutCast(order);
    const placed = order.people.map((person, index) => ({
      ...person,
      ...(layout.places[index] as { x: number; y: number }),
    }));
    expect(countFaults(placed, order.pairs)).toEqual({
      crossings: 0,
      throughPeople: 0,
      overlaps: 0,
    });
    expect(layout.faults).toBe(0);
    // Everybody stands whole inside the map.
    for (const person of placed) {
      expect(person.x - person.width / 2).toBeGreaterThanOrEqual(0);
      expect(person.x + person.width / 2).toBeLessThanOrEqual(width);
      expect(person.y - person.face / 2 + person.height).toBeLessThanOrEqual(layout.height);
    }
  });

  it('gives the same map for the same cast', () => {
    expect(layoutCast(hamletOrder(862))).toEqual(layoutCast(hamletOrder(862)));
  });

  it('gives an empty map for nobody', () => {
    const nobody = { people: [], pairs: [], width: 800, focus: null };
    expect(layoutCast(nobody)).toEqual({ height: 0, places: [], faults: 0 });
  });
});
