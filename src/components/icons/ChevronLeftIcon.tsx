/**
 * ChevronLeftIcon: the small arrow to the page before.
 * Who uses it: the pages of a list and the calendars. What it calls: PhosphorIcon.
 * Decorative: hidden from screen readers, so the control around it has the name.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { smallDrawings } from './phosphor/smallDrawings';

/**
 * Draws the icon at the size given (default 14 px) in the current text color.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function ChevronLeftIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.chevronLeft} size={size} {...iconProps} />;
}
