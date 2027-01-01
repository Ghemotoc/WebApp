/**
 * PauseIcon: the two filled bars that stop something for a while.
 * Who uses it: the moving parts of the public pages. What it calls: PhosphorIcon.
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
export function PauseIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.pause} size={size} {...iconProps} />;
}
