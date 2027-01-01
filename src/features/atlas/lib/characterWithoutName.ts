/**
 * characterWithoutName: remembers which new character a writer went to find a name for, so "Use this
 * name" comes back to that sheet and never makes a second character (S1-E21-10).
 *
 * It is kept for this tab only and goes when the tab closes: a story's address and a character's ID,
 * nothing about the person. Every read and write is wrapped, because storage can be blocked (a
 * private window); "Use this name" then opens the small page instead.
 * Who calls it: FindNameLink writes it, NewCharacterPage reads it. It calls nothing.
 */

/** Where it is kept in the tab. */
export const characterWithoutNameKey = 'character-without-name';

/** A character that waits for a name. */
export interface CharacterWithoutName {
  storySlug: string;
  characterId: string;
}

/**
 * Remembers the character.
 *
 * @param character - its story and its ID
 */
export function rememberCharacterWithoutName(character: CharacterWithoutName): void {
  try {
    sessionStorage.setItem(characterWithoutNameKey, JSON.stringify(character));
  } catch {
    // Storage is blocked: the small page asks for the story instead.
  }
}

/**
 * Reads the character that waits for a name.
 *
 * @returns the character, or null when there is none
 */
export function readCharacterWithoutName(): CharacterWithoutName | null {
  try {
    const kept: unknown = JSON.parse(sessionStorage.getItem(characterWithoutNameKey) ?? 'null');
    if (typeof kept !== 'object' || kept === null) return null;
    const { storySlug, characterId } = kept as Partial<Record<string, unknown>>;
    if (typeof storySlug !== 'string' || typeof characterId !== 'string') return null;
    return { storySlug, characterId };
  } catch {
    return null;
  }
}

/** Forgets the character, once its name is in the sheet or the character is gone. */
export function forgetCharacterWithoutName(): void {
  try {
    sessionStorage.removeItem(characterWithoutNameKey);
  } catch {
    // Nothing was kept.
  }
}
