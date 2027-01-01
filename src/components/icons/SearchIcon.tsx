/**
 * SearchIcon: the magnifying glass in a search field.
 * Who uses it: the search fields outside the top bar. What it calls: PhosphorIcon.
 * Decorative: hidden from screen readers, so the control around it has the name.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { smallDrawings } from './phosphor/smallDrawings';

/**
 * Draws the icon at the size given (default 20 px) in the current text color.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function SearchIcon({ size = 20, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.search} size={size} {...iconProps} />;
}
