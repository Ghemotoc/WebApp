/**
 * ChevronRightIcon: the small arrow of a row that leads on.
 * Who uses it: rows, links and the steps of a path. What it calls: PhosphorIcon.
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
export function ChevronRightIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={basicDrawings.chevronRight} size={size} {...iconProps} />;
}
