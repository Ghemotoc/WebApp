/**
 * HelpTopicTiles: the Help centre's sections as tiles, each with its help pages as links (G5b;
 * board Help, the grid of topics under "How can we help?"; since NEWLOOK-12b the flat Isabelline
 * tiles of board J25, kit `.hltile`).
 *
 * The board draws one tile per topic. Our topics are the sections staff give each help page in
 * the CMS, so a tile is a section heading with that section's pages under it; the pages keep their
 * order. Four tiles across on a wide screen, two on a tablet and one on a phone. An icon beside the
 * heading helps somebody in a hurry to find one tile of five (S1-E20-25).
 * Who shows it: HelpCentrePage, with the pages its search left. What it calls: withBrand, PlaceIcon.
 */

import { PlaceIcon } from '@/components/icons/PlaceIcon';
import type { HelpPageContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';
import { withBrand } from '../lib/brandText';
import { helpTopicIcon } from '../lib/helpTopicIcon';
import { WebsiteLink } from './WebsiteLink';
import { languageAttributes } from '@/lib/text-direction';

/**
 * Groups the pages by their section, keeping the sections in the order they first appear.
 *
 * @param pages - the live help pages
 * @returns [section, pages] pairs
 */
function pagesBySection(
  pages: ParsedEntry<HelpPageContent>[],
): [string, ParsedEntry<HelpPageContent>[]][] {
  const sections = new Map<string, ParsedEntry<HelpPageContent>[]>();
  for (const page of pages) {
    const section = page.content.section;
    sections.set(section, [...(sections.get(section) ?? []), page]);
  }
  return [...sections.entries()];
}

/**
 * A tile's heading with its icon. A section without a known page has words only.
 *
 * @returns the heading
 */
function TopicHeading({
  section,
  pages,
}: {
  section: string;
  pages: ParsedEntry<HelpPageContent>[];
}) {
  const icon = helpTopicIcon(pages.map((page) => page.entryKey));
  return (
    <h2 className="m-0 flex items-center gap-3 font-heading type-subheading text-ink-heading">
      {icon !== undefined && <PlaceIcon name={icon} />}
      <span className="min-w-0">{section}</span>
    </h2>
  );
}

/**
 * Renders the tiles.
 *
 * @param props.pages - the help pages to show
 * @returns the grid, or nothing when there are no pages
 */
export function HelpTopicTiles({ pages }: { pages: ParsedEntry<HelpPageContent>[] }) {
  if (pages.length === 0) return null;
  return (
    <ul className="m-0 grid list-none gap-6 p-0 sm:grid-cols-2 lg:grid-cols-4">
      {pagesBySection(pages).map(([section, sectionPages]) => (
        <li
          key={section}
          {...languageAttributes(sectionPages[0]?.languageCode)}
          className="flex min-w-0 flex-col gap-3 rounded-card bg-surface p-6"
        >
          <TopicHeading section={withBrand(section)} pages={sectionPages} />
          <ul className="m-0 flex list-none flex-col gap-1 p-0">
            {sectionPages.map((page) => (
              <li key={page.entryKey}>
                <WebsiteLink
                  to={`/help/${page.entryKey}`}
                  className="inline-flex min-h-6 items-center type-body break-words text-link underline underline-offset-3"
                >
                  {withBrand(page.content.title)}
                </WebsiteLink>
              </li>
            ))}
          </ul>
        </li>
      ))}
    </ul>
  );
}
