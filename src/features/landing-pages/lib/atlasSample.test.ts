/**
 * Tests for atlasSample and atlasSampleCast (S1-E11-93): the lines staff type for the Story
 * Atlas's sample map.
 * Calls: parseAtlasAreas, parseAtlasPeople and atlasSampleCast.
 */
import { describe, expect, it } from 'vitest';

import { relationshipKinds } from '@/features/atlas/api/characters';

import { parseAtlasAreas, parseAtlasPeople } from './atlasSample';
import { atlasSampleCast } from './atlasSampleCast';

const people = 'Ana Pavel | grandmother\nMara Rus | protagonist | protagonist\nTeo Stan | friend';

describe('the Story Atlas’s sample', () => {
  it('reads the areas with how many things each holds', () => {
    expect(parseAtlasAreas('Characters | 10\nRelationships | 11')).toEqual([
      { name: 'Characters', count: '10' },
      { name: 'Relationships', count: '11' },
    ]);
  });

  it('reads the people and who leads the story', () => {
    expect(parseAtlasPeople(people).map((person) => person.isProtagonist)).toEqual([
      false,
      true,
      false,
    ]);
  });

  it('ties two people by name, with the staff’s own words after a custom tie', () => {
    const cast = atlasSampleCast(
      people,
      'Mara Rus | friend_of | Teo Stan\nAna Pavel | custom | Mara Rus | looks after',
    );
    expect(cast.relationships).toHaveLength(2);
    expect(cast.relationships[0]).toMatchObject({
      fromId: 'person-1',
      toId: 'person-2',
      kind: 'friend_of',
    });
    expect(cast.relationships[1]?.customLabel).toBe('looks after');
  });

  it('leaves out a tie to someone who isn’t in the list, or of an unknown kind', () => {
    const cast = atlasSampleCast(
      people,
      'Mara Rus | loves | Nobody\nMara Rus | marries | Teo Stan',
    );
    expect(cast.relationships).toEqual([]);
  });

  it('takes every kind of tie the Story Atlas has', () => {
    const ties = relationshipKinds.map((kind) => `Mara Rus | ${kind} | Teo Stan | words`);
    expect(atlasSampleCast(people, ties.join('\n')).relationships).toHaveLength(ties.length);
  });
});
