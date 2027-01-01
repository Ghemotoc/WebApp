/**
 * PlayIcon: the filled triangle that starts something (DESIGN: a line can't be read there).
 * Who uses it: the video cards, in the editor and on a story. What it calls: PhosphorIcon.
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
export function PlayIcon({ size = 14, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.play} size={size} {...iconProps} />;
}
