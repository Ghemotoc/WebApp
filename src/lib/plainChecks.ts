/**
 * Small checks for an answer from the database, without a library (story S1-E1-29).
 *
 * Why: zod is about 25 KB that every visitor would download before the first page shows. The few
 * answers every page reads first are checked with these instead; zod stays for the forms and the
 * server, whose schemas load only with the page that needs them. Beside each reader is a test that
 * compares it with the zod schema of the same shape, so the two can't drift apart.
 * Who uses it: the readers every first page needs (readNotice, readPageAds, readAvatarRecipe,
 * readStoredCast, readMyWaitlist).
 */

/** An object whose fields are still unchecked. */
export type UncheckedFields = Record<string, unknown>;

/**
 * Says whether a value is an object with fields (not null and not a list).
 *
 * @param value - anything
 * @returns true for an object
 */
export function hasFields(value: unknown): value is UncheckedFields {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

/**
 * Says whether a value is a text.
 *
 * @param value - anything
 * @returns true for a text, the empty one included
 */
export function isText(value: unknown): value is string {
  return typeof value === 'string';
}

/**
 * Says whether a value is a text or null.
 *
 * @param value - anything
 * @returns true for a text or null; false when the field is missing
 */
export function isTextOrNull(value: unknown): value is string | null {
  return value === null || isText(value);
}

/**
 * Says whether a value is one of a few known words.
 *
 * @param words - the known words
 * @param value - anything
 * @returns true when the value is in the list
 */
export function isOneOf<Word extends string>(
  words: readonly Word[],
  value: unknown,
): value is Word {
  return (words as readonly unknown[]).includes(value);
}
