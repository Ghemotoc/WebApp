/**
 * SpaceSectionNav: the menu of a space's own pages, "Threads", "Settings", "Members" and
 * "Moderation log" (bundle BOOKS-7, boards F10 to F12); since NEWLOOK-9b a list in the side
 * column, the page on screen filled in the selected colour and in the heavier weight.
 *
 * Each link shows only to whoever may use that page, as SpaceToolLinks does; hiding a link is a
 * convenience, and each page and the database check again (architecture 1.8.1). The page on
 * screen carries aria-current="page" and shows by shape and weight, not colour alone (WCAG 1.4.1).
 * Who shows it: SpaceToolsLayout (the settings, members and log pages). What it calls: nothing; the space says what the reader may do.
 */
import { NavLink } from 'react-router';

import type { Space } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/** One link: where it goes and its words' key. */
interface SectionLink {
  to: string;
  labelKey: string;
}

/**
 * The pages the reader may open, in the board's order.
 *
 * @param space - the space
 * @returns the links
 */
function sectionLinksFor(space: Space): SectionLink[] {
  const { viewer, slug } = space;
  const links: SectionLink[] = [{ to: `/spaces/${slug}`, labelKey: 'sections.threads' }];
  if (viewer.canManage || viewer.canAppoint)
    links.push({ to: `/spaces/${slug}/settings`, labelKey: 'sections.settings' });
  if (viewer.powers.includes('members'))
    links.push({ to: `/spaces/${slug}/members`, labelKey: 'sections.members' });
  if (viewer.canReadLog) links.push({ to: `/spaces/${slug}/log`, labelKey: 'sections.log' });
  return links;
}

/**
 * The classes of one link: the page in view filled (the kit's .setnav current item), the others
 * plain, each a 44 px row with 12 px corners, as the settings side menu (SettingsAnchorMenu).
 *
 * @param props.isActive - true for the page in view
 * @returns the class names
 */
function sectionLinkClasses({ isActive }: { isActive: boolean }): string {
  const shared = 'flex min-h-11 items-center rounded-field px-4 type-label no-underline';
  return isActive
    ? `${shared} bg-chip-on font-semibold text-chip-on-text`
    : `${shared} font-normal text-ink hover:bg-tint`;
}

/**
 * Renders the row.
 *
 * @param props.space - the space
 * @returns a labelled navigation landmark
 */
export function SpaceSectionNav({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  return (
    <nav aria-label={t('sections.label', { name: space.name })}>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {sectionLinksFor(space).map((link) => (
          <li key={link.to} className="flex">
            <NavLink to={link.to} end className={sectionLinkClasses}>
              {t(link.labelKey)}
            </NavLink>
          </li>
        ))}
      </ul>
    </nav>
  );
}
