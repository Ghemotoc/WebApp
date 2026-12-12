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
 * @returns the classes: a 44 px row, in the selected fill for the open page
 */
export function staffMenuLinkClasses({ isActive }: { isActive: boolean }): string {
  // Board S01 (NEWLOOK-14): a 44 px row with a 12 px corner; the open page is the selected fill
  // (Revolver by day, violet at night) with white words, never a left accent bar.
  const shared = 'flex min-h-11 items-center gap-3 rounded-field px-3 type-body no-underline';
  return isActive
    ? `${shared} bg-(--quiet-pressed-bg) font-semibold text-(--quiet-pressed-text)`
    : `${shared} text-ink hover:bg-paper`;
}
