/**
 * ChevronDownIcon: the arrow of something that opens downwards.
 * Who uses it: drop-down lists, folding sections and the top bar's menus. What it calls: PhosphorIcon.
 * Decorative: hidden from screen readers, so the control around it has the name.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { basicDrawings } from './phosphor/basicDrawings';

/**
 * Draws the icon at the size given (default 14 px) in the current text color.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function ChevronDownIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={basicDrawings.chevronDown} size={size} {...iconProps} />;
}
