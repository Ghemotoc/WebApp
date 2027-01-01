/**
 * helpTopicIcon: which icon stands beside a section of the Help page (S1-E20-25).
 *
 * Staff type a section's name in each language, so the name can't say which icon it takes. The help
 * pages' own addresses are the same in every language, so the section takes the icon of its pages.
 * Who calls it: HelpTopicTiles. What it calls: nothing.
 */
import type { PlaceIconName } from '@/lib/place-icons';

/** The pages that say which topic a section is. Most how-to guides start with "how-to-". */
const iconByPage: Readonly<Record<string, PlaceIconName>> = {
  'getting-started': 'plant',
  'join-as-a-teenager': 'plant',
  'inbox-and-notifications': 'wrench',
  'plans-and-free-pro': 'wrench',
  'night-mode-and-contrast': 'wrench',
  'reporting-and-safety': 'shield',
  'warnings-limits-and-appeals': 'shield',
  'writers-rights': 'scales',
};

/** The topics whose pages share the start of their address. */
const iconByStart: readonly (readonly [string, PlaceIconName])[] = [
  ['how-to-', 'wrench'],
  ['rules-walkthrough-', 'users_three'],
];

/**
 * Finds the icon of a section by its pages.
 *
 * @param pageKeys - the addresses of the section's pages, such as "getting-started"
 * @returns the icon, or undefined when none of the pages is known
 */
export function helpTopicIcon(pageKeys: readonly string[]): PlaceIconName | undefined {
  for (const key of pageKeys) {
    const icon = iconByPage[key] ?? iconByStart.find(([start]) => key.startsWith(start))?.[1];
    if (icon !== undefined) return icon;
  }
  return undefined;
}
