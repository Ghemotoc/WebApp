/**
 * StaffMenuIcon: the icons of the staff menu, one for each group, and the sign that folds the menu.
 * Who uses it: StaffMenuGroup, StaffMenuRail and the staff sign-in. What it calls: PhosphorIcon.
 * Never for the apps: staff stay on the website (Robert, 1 Dec 2026), so icon-sets.json marks the set
 * "forApps": false. Decorative: hidden from screen readers.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { staffDrawings } from './phosphor/staffDrawings';

/** The names of the icons StaffMenuIcon can draw. */
export type StaffMenuIconName = keyof typeof staffDrawings;

/**
 * Draws one icon at the size given (default 22 px) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @param props.isFilled - true when the icon shows that something is on
 * @returns the SVG element
 */
export function StaffMenuIcon({
  name,
  size = 22,
  ...iconProps
}: IconProps & { name: StaffMenuIconName }) {
  return <PhosphorIcon drawing={staffDrawings[name]} size={size} {...iconProps} />;
}
