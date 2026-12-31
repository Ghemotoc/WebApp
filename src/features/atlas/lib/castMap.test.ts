/**
 * Tests for the faces, lines and colors of the relationship map, and for what stands out on it
 * (story S1-E17-39).
 */
import { describe, expect, it } from 'vitest';

import type { CharacterRelationship, StoryCharacter } from '../api/characters';

import { highlightOf } from './castFocus';
import { castMapOf, faceLettersOf, nameLinesOf, splitMapCast } from './castMap';

/** A character with only the parts the map reads. */
const character = (id: string, role = 'supporting') =>
  ({ id, name: id, role }) as unknown as StoryCharacter;

/** A relationship with only the parts the map reads. */
const tie = (fromId: string, kind: string, toId: string) =>
  ({ id: `${fromId}-${kind}-${toId}`, fromId, toId, kind }) as unknown as CharacterRelationship;

const people = ['Ana', 'Ion', 'Vali', 'Lup', 'Mara', 'Radu'].map((id) =>
  character(id, id === 'Ana' ? 'protagonist' : 'supporting'),
);
const ties = [
  tie('Mara', 'sibling_of', 'Radu'),
  tie('Ana', 'parent_of', 'Vali'),
  tie('Ion', 'partner_of', 'Ana'),
  tie('Ana', 'killed', 'Ion'),
  tie('Lup', 'enemy_of', 'Vali'),
];

describe('castMapOf', () => {
  const map = castMapOf(people, ties, 800);

  it('draws one line for each two people, with every kind between them', () => {
    expect(map.lines).toHaveLength(4);
    const couple = map.lines.find((line) => line.ids.join() === 'Ana,Ion');
    expect(couple?.categories).toEqual(['family', 'conflict']);
  });

  it('is the same whatever order the relationships come in', () => {
    expect(castMapOf(people, [...ties].reverse(), 800)).toEqual(map);
  });

  it('gives each family a color, the biggest family first', () => {
    expect(map.faces.map((face) => face.family)).toEqual([0, 0, 0, null, 1, 1]);
  });

  it('makes the protagonist the biggest, and everybody smaller on a phone', () => {
    const sizes = map.faces.map((face) => face.face);
    expect(Math.max(...sizes)).toBe(sizes[0]);
    const onPhone = castMapOf(people, ties, 340).faces.map((face) => face.face);
    onPhone.forEach((size, index) => expect(size).toBeLessThan(sizes[index] ?? 0));
  });

  it('leaves out a relationship with somebody who is not on the map', () => {
    expect(castMapOf(people, [tie('Ana', 'loves', 'Nobody')], 800).lines).toEqual([]);
  });
});

describe('nameLinesOf', () => {
  it('breaks a long name between words, into two lines at most', () => {
    expect(nameLinesOf('Ana', 120, 15)).toEqual(['Ana']);
    expect(nameLinesOf('Ghost of Hamlet’s father', 132, 15)).toEqual([
      'Ghost of',
      'Hamlet’s father',
    ]);
    const long = nameLinesOf('The very old keeper of the lighthouse on the northern rock', 120, 15);
    expect(long).toHaveLength(2);
    expect(long[1]).toMatch(/…$/);
  });

  it('cuts one endless word', () => {
    expect(nameLinesOf('x'.repeat(80), 120, 15)[0]).toMatch(/^x+…$/);
  });

  it('breaks a Japanese name, which has no spaces', () => {
    expect(nameLinesOf('長い名前の登場人物さん', 100, 15)).toHaveLength(2);
  });
});

describe('faceLettersOf', () => {
  it('takes the first letters of two words, without “of” and “the”', () => {
    expect(faceLettersOf('Ghost of Hamlet’s father')).toBe('GH');
    expect(faceLettersOf('The Nurse')).toBe('N');
    expect(faceLettersOf('ștefan')).toBe('Ș');
    expect(faceLettersOf('The')).toBe('T');
  });
});

describe('splitMapCast', () => {
  it('keeps characters with no relationship off the map', () => {
    expect(splitMapCast(['Ana', 'Vali', 'Zoe'], ties)).toEqual({
      onMap: ['Ana', 'Vali'],
      offMap: ['Zoe'],
    });
  });
});

describe('highlightOf', () => {
  const { lines } = castMapOf(people, ties, 800);

  it('is nothing at rest', () => {
    expect(highlightOf(lines, null)).toBeNull();
  });

  it('brings out a person with everybody they know and every kind between them', () => {
    const highlight = highlightOf(lines, { type: 'person', id: 'Ana' });
    expect([...(highlight?.people ?? [])].sort()).toEqual(['Ana', 'Ion', 'Vali']);
    expect([...(highlight?.lines.values() ?? [])]).toEqual([['family', 'conflict'], ['family']]);
  });

  it('brings out only the lines of a picked kind', () => {
    const highlight = highlightOf(lines, { type: 'kind', category: 'conflict' });
    expect([...(highlight?.people ?? [])].sort()).toEqual(['Ana', 'Ion', 'Lup', 'Vali']);
    expect([...(highlight?.lines.values() ?? [])]).toEqual([['conflict'], ['conflict']]);
  });
});
