/**
 * HelpGroups: the Help pages in six boxes, one for each group, with a row for each page (S1-E20-04,
 * board R3-HelpRows; approved by Robert, 31 Dec 2026).
 *
 * The database gives every page its group and its place, once for every language, so the boxes and
 * the rows stand in the same order everywhere. A page that staff haven't put in a group yet stands
 * at the end, under the section its text names. Three boxes across on a computer, two on a tablet
 * and one on a phone.
 * Who shows it: HelpCentrePage, with the pages its search left. What it calls: BoxCard, LinkRows,
 * HelpGroupIcon, withBrand and useWebsiteLink (a row keeps the page's language).
 */
import { HelpGroupIcon } from '@/components/icons/HelpGroupIcon';
import { BoxCard } from '@/components/ui/BoxCard';
import { LinkRows } from '@/components/ui/LinkRows';
import { languageAttributes } from '@/lib/text-direction';
import type { HelpPageContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';
import { useWebsiteLink } from '../hooks/useWebsitePlace';
import { withBrand } from '../lib/brandText';

/** A help page as the site reads it. */
type HelpPage = ParsedEntry<HelpPageContent>;

/**
 * Puts the pages under their groups, keeping the groups in the order they first appear.
 *
 * @param pages - the live help pages, in order
 * @returns the pages of each group; the first page names the group
 */
function pagesByGroup(pages: HelpPage[]): HelpPage[][] {
  const groups = new Map<string, HelpPage[]>();
  for (const page of pages) {
    const key = page.content.group ?? `section:${page.content.section}`;
    groups.set(key, [...(groups.get(key) ?? []), page]);
  }
  return [...groups.values()];
}

/**
 * One group: its name with its icon, and a row for each page.
 *
 * @param props.pages - the group's pages, at least one
 * @returns the box
 */
function GroupBox({ pages }: { pages: HelpPage[] }) {
  const linkTo = useWebsiteLink();
  const first = pages[0]?.content;
  return (
    <BoxCard
      className="w-full"
      title={
        <span className="flex items-center gap-3">
          {first?.group !== undefined && <HelpGroupIcon group={first.group} />}
          <span className="min-w-0">{withBrand(first?.section ?? '')}</span>
        </span>
      }
    >
      <LinkRows
        rows={pages.map((page) => ({
          to: linkTo(`/help/${page.entryKey}`),
          label: withBrand(page.content.title),
        }))}
      />
    </BoxCard>
  );
}

/**
 * Renders the boxes.
 *
 * @param props.pages - the help pages to show, in order
 * @returns the grid, or nothing when there are no pages
 */
export function HelpGroups({ pages }: { pages: HelpPage[] }) {
  if (pages.length === 0) return null;
  return (
    <ul className="m-0 grid list-none gap-6 p-0 md:grid-cols-2 lg:grid-cols-3">
      {pagesByGroup(pages).map((groupPages) => (
        <li
          key={groupPages[0]?.entryKey}
          {...languageAttributes(groupPages[0]?.languageCode)}
          className="flex min-w-0"
        >
          <GroupBox pages={groupPages} />
        </li>
      ))}
    </ul>
  );
}
