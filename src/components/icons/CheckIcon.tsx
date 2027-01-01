/**
 * CheckIcon: the tick of something chosen or done (story S1-E1-03).
 * Who uses it: selected chips, lists of steps and the week strip. What it calls: PhosphorIcon.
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
export function CheckIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={basicDrawings.check} size={size} {...iconProps} />;
}
