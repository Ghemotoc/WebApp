/**
 * PlaceIcon: the icon beside a topic of the Help page or a row of a public page (S1-E20-25; chosen by
 * DESIGN, 1 Jan 2027). Always 24 px, in the heading color and without a tile behind it.
 *
 * A set of its own, because only the Help page and the landing pages need it.
 * Hidden from screen readers, because the words beside it say the same.
 * Who uses it: HelpTopicTiles, TermBlocks and TwoListsBlock. What it calls: PhosphorIcon.
 */
import type { PlaceIconName } from '@/lib/place-icons';

import { placeDrawings } from './phosphor/placeDrawings';
import { PhosphorIcon } from './PhosphorIcon';

/**
 * Draws one icon.
 *
 * @param props.name - which icon
 * @returns the SVG element
 */
export function PlaceIcon({ name }: { name: PlaceIconName }) {
  return (
    <PhosphorIcon drawing={placeDrawings[name]} size={24} className="shrink-0 text-ink-heading" />
  );
}
