/**
 * CookbookDoorIcon: the icon on each genre door under the Cookbooks and guides shelf on Read (COOK-4e,
 * board K06): a pot for Cookery and Food and drink, a wrench for Crafts and making and a house for
 * Home and garden.
 *
 * A set of its own, because only the Read page's doors need it.
 * Hidden from screen readers, because the door's genre name carries the words.
 * Who uses it: src/features/discovery/components/CookbookShelf.tsx. What it calls: PhosphorIcon.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { doorDrawings } from './phosphor/doorDrawings';

/** The doors' icons. */
export type CookbookDoorIconName = keyof typeof doorDrawings;

/**
 * Draws one door icon at the size given (default 24 px, the board's) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function CookbookDoorIcon({
  name,
  size = 24,
  ...iconProps
}: IconProps & { name: CookbookDoorIconName }) {
  return <PhosphorIcon drawing={doorDrawings[name]} size={size} {...iconProps} />;
}
