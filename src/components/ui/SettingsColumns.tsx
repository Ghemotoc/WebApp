/**
 * SettingsColumns: the two columns of a settings page in the new look (kit `.setp`; boards D07,
 * F07 and F10): a 260 px side column (breadcrumb, title, menu, preview) that stays in view while
 * the page scrolls, and the boxes beside it, at most 860 px wide, 56 px apart. Under 1024 px the
 * side column sits above the boxes.
 *
 * Who uses it: NewSpacePage and SpaceSettingsPage (NEWLOOK-9b); Story settings (D07) draws the
 * same grid itself. What it calls: nothing.
 */
import type { ReactNode } from 'react';

/** What the columns hold. */
export interface SettingsColumnsProps {
  /** The side column: breadcrumb, heading, menu and preview. */
  side: ReactNode;
  /** The boxes and the save row. */
  children: ReactNode;
}

/**
 * Renders the grid.
 *
 * @returns the side column and the main column
 */
export function SettingsColumns({ side, children }: SettingsColumnsProps) {
  return (
    <div className="grid grid-cols-1 items-start gap-8 min-[1024px]:grid-cols-[260px_minmax(0,860px)] min-[1024px]:gap-14">
      <div className="flex min-w-0 flex-col gap-4 min-[1024px]:sticky min-[1024px]:top-6">
        {side}
      </div>
      <div className="flex min-w-0 flex-col gap-5">{children}</div>
    </div>
  );
}
