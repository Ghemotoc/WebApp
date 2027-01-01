/**
 * HelpGroupIcon: the icon beside the name of a group on the Help page (S1-E20-25, S1-E20-04).
 * Always 24 px, in the heading color and without a tile behind it.
 *
 * Hidden from screen readers, because the name beside it says the same.
 * Who uses it: HelpGroups. What it calls: PhosphorIcon.
 */
import type { HelpGroupKey } from '@/schemas/websiteContent';

import { helpDrawings } from './phosphor/helpDrawings';
import { PhosphorIcon } from './PhosphorIcon';

/**
 * Draws one icon.
 *
 * @param props.group - which of the six groups
 * @returns the SVG element
 */
export function HelpGroupIcon({ group }: { group: HelpGroupKey }) {
  return (
    <PhosphorIcon drawing={helpDrawings[group]} size={24} className="shrink-0 text-ink-heading" />
  );
}
