/**
 * The words for one line of a same-name pair on "What <book> brings" (PREMIUM-2c, board E41):
 * its label (the character sheet's or the Story world entry's) and its value (a role in words).
 *
 * Who calls it: SeriesJoinSide, SeriesJoinMergePicks and SeriesJoinForm (the note "Use the series
 * one here" keeps in Ideas). What it calls: the Atlas words it is given.
 */

/** The translate function the words come from. */
type Translate = (key: string, options?: Record<string, unknown>) => string;

/**
 * The words for one line's label.
 *
 * @param key - 'role', 'sheet.<field>', 'body' or 'tags'
 * @param t - the Atlas words
 * @returns the label the character sheet or the Story world entry uses
 */
export function lineLabelOf(key: string, t: Translate): string {
  if (key.startsWith('sheet.')) return t(`characters.fields.${key.slice(6)}`);
  return t(`series.join.pair.${key}`);
}

/**
 * The words for one line's value: a role in words, everything else as written.
 *
 * @param key - the line's key
 * @param value - the stored value
 * @param t - the Atlas words
 * @returns the value to show
 */
export function lineValueOf(key: string, value: string, t: Translate): string {
  if (key === 'role' && value !== '') return t(`characters.role.${value}`);
  return value;
}
