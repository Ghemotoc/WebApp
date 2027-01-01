/**
 * CrossIcon: the × that closes a window or removes an entry.
 * Who uses it: every dialog, the tag field and the picture checks. What it calls: PhosphorIcon.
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
export function CrossIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={basicDrawings.close} size={size} {...iconProps} />;
}
