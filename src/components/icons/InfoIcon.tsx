/**
 * InfoIcon: the "i" in its circle, inside every i button. It is Phosphor's drawing, circle included,
 * so the button draws no circle of its own (S1-E16-63; DESIGN, 1 Jan 2027).
 * Why a drawing and not a letter: a letter follows the font and the capitals around it, and once
 * showed as a capital "I" off center (Robert, 12 Dec 2026).
 * Who uses it: InfoTooltip. What it calls: PhosphorIcon.
 * Decorative: hidden from screen readers, so the button keeps its own accessible name.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { smallDrawings } from './phosphor/smallDrawings';

/**
 * Draws the "i" at the size given (default 20 px) in the current text color.
 *
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function InfoIcon({ size = 20, ...iconProps }: IconProps) {
  return <PhosphorIcon drawing={smallDrawings.info} size={size} {...iconProps} />;
}
