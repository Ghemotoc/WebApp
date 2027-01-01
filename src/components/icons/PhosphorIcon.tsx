/**
 * PhosphorIcon: draws one of Phosphor's icons (S1-E16-63; Robert, 1 Jan 2027: Phosphor on the website
 * and Android). Every icon component of the website calls it: NavIcon, ActionIcon, CheckIcon and the
 * others in this folder, each with its own short set of drawings.
 *
 * Phosphor's drawings are filled shapes on a grid of 256, so an icon has no line width. A small icon
 * takes another drawing, the bold one, because thin lines fade under 20 px (DESIGN, 1 Jan 2027).
 * The filled drawing means "on" or "you are here", such as a liked story or the open tab.
 * Decorative: hidden from screen readers. The control around it has the name.
 */
import type { SVGProps } from 'react';

/** The drawings of one icon, by weight. A set holds only the weights that the website shows. */
export interface IconDrawing {
  regular?: string;
  bold?: string;
  fill?: string;
}

/** What every icon component takes besides its name: a size in pixels and the "on" state. */
export type IconProps = SVGProps<SVGSVGElement> & {
  size?: number;
  /** True when the icon shows that something is on, such as a saved bookmark. */
  isFilled?: boolean;
};

/** From this size on, an icon is drawn with Phosphor's regular lines. */
const regularFromSize = 20;

/**
 * Picks the drawing for a size and a state, and takes the nearest one when a set doesn't hold it.
 *
 * @returns the path data, or undefined for an empty drawing.
 */
function pathFor(drawing: IconDrawing, size: number, isFilled: boolean): string | undefined {
  const { regular, bold, fill } = drawing;
  const inOrder = size < regularFromSize ? [bold, regular, fill] : [regular, bold, fill];
  if (isFilled) inOrder.unshift(fill);
  return inOrder.find((path) => path !== undefined);
}

/**
 * Draws the icon in the current text color.
 *
 * @param props.drawing - the icon's drawings
 * @param props.size - width and height in pixels
 * @param props.isFilled - true for the filled drawing
 * @returns the SVG element
 */
export function PhosphorIcon({
  drawing,
  size = 16,
  isFilled = false,
  ...svgProps
}: IconProps & { drawing: IconDrawing }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 256 256"
      fill="currentColor"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      <path d={pathFor(drawing, size, isFilled)} />
    </svg>
  );
}
