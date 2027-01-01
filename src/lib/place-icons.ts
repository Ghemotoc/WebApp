/**
 * The names of the icons that stand beside a topic or a row on the public pages (S1-E20-25).
 *
 * The drawings are in src/components/icons/phosphor/placeDrawings.ts. landing_row_icon_problems() in
 * the database holds the same list, so a page can't be published with a name that draws nothing.
 * Who uses it: PlaceIcon, HelpTopicTiles and the landing pages' blocks with rows.
 */
export const placeIconNames = [
  'plant',
  'wrench',
  'shield',
  'users_three',
  'scales',
  'tag',
  'lock',
  'megaphone',
  'signature',
  'globe',
  'chats_circle',
] as const;
export type PlaceIconName = (typeof placeIconNames)[number];

/**
 * Reads a block's icons, one for each row in order ("tag, lock, globe").
 *
 * @param names - the names with commas between them, or undefined
 * @returns the icons by row; undefined for a name that isn't in the list, so no row gets a wrong one
 */
export function parseRowIcons(names: string | undefined): (PlaceIconName | undefined)[] {
  if (names === undefined || names.trim() === '') return [];
  return names.split(',').map((name) => placeIconNames.find((known) => known === name.trim()));
}
