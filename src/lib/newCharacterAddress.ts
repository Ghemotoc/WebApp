/**
 * newCharacterAddress: the addresses between the names' pages and the Story Atlas (S1-E21-10): the
 * small page that makes a character with a name already in its field, and the form that starts a
 * story for it.
 *
 * Who calls it: UseNameLink (names), NewCharacterPage (Story Atlas) and useNewStoryForm (Write).
 * It calls nothing. The name is a real first or last name
 * from our public list, never the two together, or what the writer typed over it on that page; it is never saved here.
 */

/** The page with the name, the story and "Create character". */
export const newCharacterPagePath = '/plan/new-character';

/** The longest name a character can have (story_characters, in the database). */
export const longestCharacterName = 120;

/**
 * Reads a name from an address. Anybody can write an address, so a name that the sheet wouldn't
 * take is left out; the page shows the rest as text only.
 *
 * @param value - the `name` value, or null without one
 * @returns the name without spaces around it, or '' for none
 */
export function nameFromAddress(value: string | null): string {
  const name = (value ?? '').trim();
  const hasHiddenSigns = /\p{Cc}/u.test(name);
  return hasHiddenSigns || name.length > longestCharacterName ? '' : name;
}

/**
 * The page that makes a character.
 *
 * @param name - the name to put in the field
 * @param storySlug - the story to choose there, for a writer who has just started it
 * @returns the address, such as "/plan/new-character?name=Ylva"
 */
export function newCharacterPath(name: string, storySlug?: string): string {
  const query = new URLSearchParams({ name });
  if (storySlug !== undefined) query.set('story', storySlug);
  return `${newCharacterPagePath}?${query.toString()}`;
}

/**
 * Where "Use this name" goes.
 *
 * @param name - the name
 * @param isMember - true for somebody who is logged in
 * @returns the page that makes a character; for a visitor the sign-up page, which leads there
 *   afterwards, and so does "Log in" on it
 */
export function pathToUseName(name: string, isMember: boolean): string {
  const path = newCharacterPath(name);
  return isMember ? path : `/sign-up?next=${encodeURIComponent(path)}`;
}

/**
 * The new-story form that comes back to the character (`from=character`).
 *
 * @param name - the name that waits
 * @returns the address
 */
export function newStoryForCharacterPath(name: string): string {
  return `/write/new?${new URLSearchParams({ from: 'character', name }).toString()}`;
}
