/**
 * ArrowRightIcon: the arrow after a link to another page.
 * Who uses it: the public pages and the cards. What it calls: PhosphorIcon.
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
export function ArrowRightIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.arrowRight} size={size} {...iconProps} />;
}
