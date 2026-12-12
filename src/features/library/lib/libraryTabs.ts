/**
 * libraryTabs: the Library's four tabs (board C01, NEWLOOK-6): Shelves, Reading lists, Following
 * and History, kept in the address as ?tab= so a tab can be linked to and Back goes back to it.
 * Who uses it: LibraryTabs (the links) and LibraryPage (which part to show). It calls nothing.
 */

/** The tabs, in the order the board draws them. */
export const libraryTabs = ['shelves', 'lists', 'following', 'history'] as const;

/** One of the tabs. */
export type LibraryTab = (typeof libraryTabs)[number];

/**
 * The tab an address asks for; Shelves when it names none or one that doesn't exist.
 *
 * @param value - the ?tab= value, or null
 * @returns the tab
 */
export function libraryTabFrom(value: string | null): LibraryTab {
  const found = libraryTabs.find((tab) => tab === value);
  return found ?? 'shelves';
}

/**
 * The address of a tab: /library for Shelves, /library?tab=<tab> for the others.
 *
 * @param tab - the tab
 * @returns the address
 */
export function libraryTabAddress(tab: LibraryTab): string {
  return tab === 'shelves' ? '/library' : `/library?tab=${tab}`;
}
