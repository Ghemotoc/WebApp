/**
 * Tests for the values the Change form starts with (story S1-E17-41): it holds the relationship as
 * it is, a cousin is ready to be picked, and Save without a change is spotted.
 */
import { describe, expect, it } from 'vitest';

import type { CharacterRelationship } from '../api/characters';

import { draftFromRelationship, isUnchanged } from './relationshipDraft';

/** Ana is a friend of Vali, with a note. */
const friends: CharacterRelationship = {
  id: 'link-1',
  fromId: 'ana',
  toId: 'vali',
  kind: 'friend_of',
  customLabel: '',
  reverseLabel: '',
  cousinDegree: null,
  cousinRemoved: null,
  note: 'Since school.',
  fromSeries: false,
};

describe('changing a relationship', () => {
  it('starts with the relationship as it is saved', () => {
    expect(draftFromRelationship(friends)).toMatchObject({
      fromId: 'ana',
      toId: 'vali',
      kind: 'friend_of',
      note: 'Since school.',
    });
  });

  it('has a first cousin ready in case the writer picks Cousin of', () => {
    expect(draftFromRelationship(friends)).toMatchObject({ cousinDegree: 1, cousinRemoved: 0 });
    expect(draftFromRelationship({ ...friends, kind: 'cousin_of', cousinDegree: 3 })).toMatchObject(
      { cousinDegree: 3 },
    );
  });

  it('knows when nothing was changed', () => {
    const draft = draftFromRelationship(friends);
    expect(isUnchanged(friends, draft)).toBe(true);
    expect(isUnchanged(friends, { ...draft, note: '' })).toBe(false);
    expect(isUnchanged(friends, { ...draft, fromId: 'vali', toId: 'ana' })).toBe(false);
  });
});
