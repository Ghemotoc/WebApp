/**
 * readStoredCast: a play's stored list of characters, without a library (LAYOUTS-2, S1-E1-29).
 *
 * Who calls it: the reader (api/chapter.ts), the editor (features/writing/api/playCast.ts) and the
 * Word export. The same rules as castMemberSchema in src/schemas/playCast.ts, which the editor's
 * form uses; readStoredCast.test.ts compares the two. Every page loads the reader's calls, so this
 * one stays free of zod (src/lib/plainChecks.ts says why).
 */
import { hasFields, isText } from '@/lib/plainChecks';
import type { CastMember } from '@/schemas/playCast';

/** The longest name and the longest note, as MAXIMUM_CAST_… in src/schemas/playCast.ts. */
const longest = { name: 40, note: 80 };

/**
 * Reads one stored character.
 *
 * @param entry - one item of the stored list
 * @returns the character, or null when the entry isn't well formed
 */
function castMemberFrom(entry: unknown): CastMember | null {
  if (!hasFields(entry) || !isText(entry.name)) return null;
  // A character saved without a note has an empty one.
  const storedNote = entry.note === undefined ? '' : entry.note;
  if (!isText(storedNote)) return null;
  const name = entry.name.trim();
  const note = storedNote.trim();
  const fits = name !== '' && name.length <= longest.name && note.length <= longest.note;
  return fits ? { name, note } : null;
}

/**
 * Reads a stored cast, keeping what is well formed: an entry that doesn't fit is dropped rather
 * than breaking the page.
 *
 * @param stored - stories.play_cast as the database gives it
 * @returns the characters, in the writer's order
 */
export function readStoredCast(stored: unknown): CastMember[] {
  if (!Array.isArray(stored)) return [];
  return stored.map(castMemberFrom).filter((member) => member !== null);
}
