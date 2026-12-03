/**
 * StaffBar: the top bar of the admin site (story S1-E1-03; mounted by S1-E11-01).
 *
 * Board values (staff canvas v12, TopBar; S1-E11-40): one frosted bar across the full width under a
 * 4 px Staff strip, with the emblem and wordmark (BrandMark, LOGO-1) and a "Staff" tag, the staff
 * areas in a wrapping row when a page passes them, then the person's name and role, and Sign out. Staff screens use plain components and no doodles (CLAUDE.md, Designs).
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
import { NavLink } from 'react-router';

import type { NavigationItem } from '@/app/navigation';
import { Button } from '@/components/ui/Button';
import { BrandMark } from '@/features/branding/components/BrandMark';

/** What the staff bar needs. */
export interface StaffBarProps {
  /** The area links; leave out (as the admin frame does since DASH-1) for a bar without them. */
  navigationItems?: NavigationItem[];
  staffName: string;
  roleLabel: string;
  onSignOut: () => void;
  /** Extra controls before the name (S1-E11-01); the admin frame passes none. */
  endSlot?: ReactNode;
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
}: StaffBarProps) {
  const { t } = useTranslation();
  // A bar with links is a navigation landmark; without them it is just the header's island, so a
  // screen reader never hears two navigations named "Staff" (DASH-1).
  const hasLinks = navigationItems.length > 0;
  const Island = hasLinks ? 'nav' : 'div';

  return (
    // The staff canvas's top bar (S1-E11-40, staff canvas v12, TopBar board): one frosted bar across
    // the full width, 64 px tall under a 4 px Staff strip, so staff always know they are in the
    // admin site (plum by day, grey at night: --staff-strip). It is the one glass left on staff
    // pages, as the nav bars are on member pages; it sits below the notch on phones (CALM-1).
    <header className="sticky top-0 z-30 border-t-4 border-b border-t-(--staff-strip) border-b-(--line-box) bg-(image:--nav-bar-bg) pt-[env(safe-area-inset-top)] backdrop-blur-lg">
      <Island
        aria-label={hasLinks ? t('staff.navigation') : undefined}
        className="flex min-h-16 flex-wrap items-center gap-x-6 gap-y-2 px-6 py-2"
      >
        <span className="inline-flex min-h-11 items-center gap-3">
          {/* The emblem and the name, as in the public top bar (LOGO-1: the logo on every platform). */}
          <span className="inline-flex type-subheading text-ink-heading">
            <BrandMark />
          </span>
          {/* The Staff tag beside the logo (S1-E11-40): the strip's colour, in kicker type. */}
          <span className="inline-flex items-center rounded-full bg-(--staff-strip) px-3 py-1 type-kicker text-(--on-staff-strip)">
            {t('staff.pill')}
          </span>
        </span>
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
        <div className="ml-auto flex flex-wrap items-center gap-3">
          {endSlot}
          <span className="flex flex-col items-end">
            <span className="type-label text-ink">{staffName}</span>
            <span className="type-meta text-ink-muted">{roleLabel}</span>
          </span>
          <Button variant="secondary" onClick={onSignOut}>
            {t('staff.signOut')}
          </Button>
        </div>
      </Island>
    </header>
  );
}
