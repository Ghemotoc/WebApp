/**
 * GuideAreaIcon: the icon on each area card of the Guides home (NEWLOOK-4d, board A11): a plant for a
 * start, two people for characters, an open book for scenes, a list for serial writing, a feather for
 * poems and plays and a paper plane for edit and share. "page" is the sheet on every guide card.
 *
 * A set of its own, because only the guide pages and the staff guide editor need it.
 * Hidden from screen readers, because the card's title carries the words.
 * Who uses it: GuideAreaCards (Guides home) and GuideCard. What it calls: PhosphorIcon.
 * The area names are guideAreaIcons in src/schemas/guides.ts, which the CMS content keeps.
 */
import type { GuideAreaIconName } from '@/schemas/guides';

import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { guideDrawings } from './phosphor/guideDrawings';

/** The area icons staff can pick, plus "page", which is never an area's icon. */
type GuideIconName = GuideAreaIconName | 'page';

/**
 * Draws one area icon at the size given (default 22 px, the board's) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function GuideAreaIcon({
  name,
  size = 22,
  ...iconProps
}: IconProps & { name: GuideIconName }) {
  return <PhosphorIcon drawing={guideDrawings[name]} size={size} {...iconProps} />;
}
