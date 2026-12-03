/**
 * staffMenuLinkClasses: how a link in the staff side menu looks, plain or for the open page
 * (bundle DASH-1; shared by the group links and the Pinned list since S1-E11-42).
 *
 * Who calls it: components/StaffMenuGroup.tsx and components/StaffPinnedList.tsx, as a NavLink's
 * className.
 * What it calls: nothing.
 */

/**
 * The classes of one menu link.
 *
 * @param props.isActive - true when the link is the page being shown (NavLink says so)
 * @returns the classes: a 44 px row, highlighted for the open page
 */
export function staffMenuLinkClasses({ isActive }: { isActive: boolean }): string {
  const shared =
    'flex min-h-11 items-center rounded-field px-3 type-body no-underline hover:bg-tint';
  return isActive ? `${shared} bg-tint font-semibold text-ink-heading` : `${shared} text-ink`;
}
