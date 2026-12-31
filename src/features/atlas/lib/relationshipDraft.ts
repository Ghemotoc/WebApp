/**
 * A saved relationship as the form's starting values, for Change (story S1-E17-41).
 *
 * Who calls it: AddRelationshipForm (the filled-in form) and ChangeRelationshipDialog (whether
 * anything changed). What it calls: nothing.
 */
import type { CharacterRelationship, NewRelationship } from '../api/characters';

/**
 * The form's values for one saved relationship.
 *
 * @param relationship - the relationship as it is saved
 * @returns the draft; a first cousin of the same generation is ready in case the writer picks
 *   "Cousin of", as on a blank form
 */
export function draftFromRelationship(relationship: CharacterRelationship): NewRelationship {
  return {
    fromId: relationship.fromId,
    toId: relationship.toId,
    kind: relationship.kind,
    customLabel: relationship.customLabel,
    reverseLabel: relationship.reverseLabel,
    cousinDegree: relationship.cousinDegree ?? 1,
    cousinRemoved: relationship.cousinRemoved ?? 0,
    note: relationship.note,
  };
}

/**
 * Whether the writer pressed Save without changing anything, so nothing is sent and no Undo shows.
 *
 * @param relationship - the relationship as it is saved
 * @param draft - the form's values
 * @returns true when every value is as it was
 */
export function isUnchanged(relationship: CharacterRelationship, draft: NewRelationship): boolean {
  const before = draftFromRelationship(relationship);
  return (Object.keys(before) as (keyof NewRelationship)[]).every(
    (part) => before[part] === draft[part],
  );
}
