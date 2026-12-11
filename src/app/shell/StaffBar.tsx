/**
 * StaffBar: the top bar of the admin site (story S1-E1-03; mounted by S1-E11-01).
 *
 * Board values (new-look board S01-StaffToday, NEWLOOK-14; it replaces staff canvas v12): one matte
 * lilac bar across the full width under a 4 px Staff strip (Revolver by day, violet at night), 72 px
 * tall with no blur, holding the emblem and wordmark (BrandMark, LOGO-1), the "Staff" tag, the
 * find field (startSlot: Ctrl K), the staff areas in a wrapping row when a page passes them, then
 * "Back to the website", the person's name and role, and Sign out. The board's avatar menu is not
 * built: the name and Sign out stay in sight (docs/board-fixes.md). Staff screens use plain
 * components and no doodles (CLAUDE.md, Designs).
 * Showing an area in this menu is a convenience, never the protection: the database checks the
 * role on every staff action (architecture 1.8.1).
 * Who uses it: the /design page, which passes the board's area links, and StaffLayout (the admin
 * frame, S1-E11-01), which passes no links and, since bundle FIX-3, no language drop-down (the
 * staff footer has it): since
 * DASH-1 the areas sit in the grouped side menu (StaffSideMenu), so the bar is a plain header
 * there, and the side menu is the one navigation named "Staff".
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, NavLink } from 'react-router';

import type { NavigationItem } from '@/app/navigation';
import { ArrowRightIcon } from '@/components/icons/ArrowRightIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { StaffBarBrand } from './StaffBarBrand';

/** What the staff bar needs. */
export interface StaffBarProps {
  /** The area links; leave out (as the admin frame does since DASH-1) for a bar without them. */
  navigationItems?: NavigationItem[];
  staffName: string;
  roleLabel: string;
  onSignOut: () => void;
  /** Extra controls before the name (S1-E11-01); the admin frame passes none. */
  endSlot?: ReactNode;
  /** A control right after the Staff tag: the admin frame's find field (S01, NEWLOOK-14). */
  startSlot?: ReactNode;
}

/** A staff link's classes: bold and underlined in the thread colour when it is the current area. */
function staffLinkClasses({ isActive }: { isActive: boolean }): string {
  const shared = 'inline-flex min-h-11 items-center border-b-2 no-underline';
  return isActive
    ? `${shared} border-(--thread) font-semibold text-ink-heading`
    : `${shared} border-transparent text-ink-muted`;
}

/**
 * Renders the staff bar.
 *
 * @returns the header with the staff navigation
 */
export function StaffBar({
  navigationItems = [],
  staffName,
  roleLabel,
  onSignOut,
  endSlot,
  startSlot,
}: StaffBarProps) {
  const { t } = useTranslation();
  // A bar with links is a navigation landmark; without them it is just the header's island, so a
  // screen reader never hears two navigations named "Staff" (DASH-1).
  const hasLinks = navigationItems.length > 0;
  const Island = hasLinks ? 'nav' : 'div';

  return (
    // The staff top bar (board S01, NEWLOOK-14): one matte lilac bar across the full width, 72 px
    // under the 4 px Staff strip, so staff always know they are in the admin site. Nothing is glass
    // in the new look, so it has no blur; it sits below the notch on phones (CALM-1). It stays put
    // only from 1024 px: on a phone its wrapped rows would cover the page under it (axe target-size).
    <header className="z-30 border-t-4 lg:sticky lg:top-0 border-b border-t-(--staff-strip) border-b-(--panel-border) bg-(image:--nav-bar-bg) pt-[env(safe-area-inset-top)]">
      <Island
        aria-label={hasLinks ? t('staff.navigation') : undefined}
        className="flex min-h-18 flex-wrap items-center gap-x-5 gap-y-2 px-6 py-2"
      >
        <StaffBarBrand />
        {startSlot}
        {hasLinks && (
          <ul className="m-0 flex flex-[1_1_420px] list-none flex-wrap justify-center gap-x-6 gap-y-1 p-0 type-body">
            {navigationItems.map((item) => (
              <li key={item.labelKey}>
                <NavLink to={item.href} end className={staffLinkClasses}>
                  {t(item.labelKey)}
                </NavLink>
              </li>
            ))}
          </ul>
        )}
        {/* Wraps on narrow phones, so nothing pushes the page sideways (CLAUDE.md rule 21). */}
        <div className="ml-auto flex flex-wrap items-center gap-4">
          {endSlot}
          {/* Back to the member site, a quiet small button with its arrow (S01). */}
          <Link
            to="/"
            className={buttonClassName({ variant: 'secondary', size: 'small' }, 'gap-2')}
          >
            {t('staff.backToWebsite')}
            <ArrowRightIcon />
          </Link>
          <span className="flex flex-col items-end">
            <span className="type-label text-ink">{staffName}</span>
            <span className="type-meta text-ink-muted">{roleLabel}</span>
          </span>
          <Button variant="secondary" size="small" onClick={onSignOut}>
            {t('staff.signOut')}
          </Button>
        </div>
      </Island>
    </header>
  );
}
