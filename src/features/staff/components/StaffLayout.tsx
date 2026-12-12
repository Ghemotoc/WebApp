/**
 * StaffLayout: the frame around every admin page: skip link, staff bar, the grouped side menu
 * beside the page, staff footer (story S1-E11-01; side menu DASH-1; architecture 1.8.1 and 1.8.2).
 *
 * Who uses it: the router wraps every /staff route in it (src/app/router.tsx); the page itself
 * appears where <Outlet /> is. It is loaded on its own, so staff code never ships in the reader's
 * bundle (architecture 1.8.1).
 * What it shows: for a person with a staff role, the bar, the side menu with only the areas the
 * database allows them (useMyStaffAccess → my_staff_areas()) and the page. For a visitor, the staff
 * sign-in page (/staff/sign-in, board S13, NEWLOOK-14), which brings them back to the address they
 * asked for; for a member, the "This part is for staff" page instead of any staff page. For a staff member whose session isn't
 * a Google Workspace sign-in once the staff domain is set (S1-E2-07b), the page that asks them to
 * sign in with Google (StaffWorkspaceSignIn). For a staff member whose 12-hour staff session has
 * run out, the "Sign in again" page (StaffSessionEnded, DASH-1). The server refuses everything on its
 * own as well: every staff read and write goes through policies and admin_* functions that ask
 * staff_may(); this frame only keeps a member from seeing empty staff screens.
 * What it calls: useMyStaffAccess, staffAreas.ts (which areas have a page), StaffSideMenu,
 * StaffPinButton, StaffSearchButton, StaffAccessRefused, StaffSignInRedirect, StaffWorkspaceSignIn, StaffSessionEnded and StaffBrowserBars (the phone's
 * bars in the staff area's page colour, CALM-1).
 */
import { useRemoveBootPlaceholder } from '@/lib/loading/bootPlaceholder';
import { useTranslation } from 'react-i18next';
import { Outlet, useNavigate } from 'react-router';

import { PageScrollRestoration } from '@/app/shell/PageScrollRestoration';
import { StaffBar } from '@/app/shell/StaffBar';
import { BrandTabIcon } from '@/features/branding/components/BrandTabIcon';
import { signOutHere } from '@/features/auth/api/signIn';
import { useAccountLanguage } from '@/features/language/hooks/useAccountLanguage';
import { useAccountAppearance } from '@/features/theme/hooks/useAccountAppearance';
import { SafetyContactWarningBanner } from '@/features/safety/components/SafetyContactWarningBanner';
import { getSupabaseClient } from '@/lib/supabase';

import { useMyStaffAccess } from '../hooks/useMyStaffAccess';
import { registerStaffTranslations } from '../registerStaffTranslations';
import { pagesForAreas } from '../staffAreas';

import { StaffAccessRefused } from './StaffAccessRefused';
import { StaffBrowserBars } from './StaffBrowserBars';
import { StaffFooter } from './StaffFooter';
import { StaffSessionEnded } from './StaffSessionEnded';
import { StaffPinButton } from './StaffPinButton';
import { StaffSearchButton } from './StaffSearchButton';
import { StaffSideMenu } from './StaffSideMenu';
import { StaffSignInRedirect } from './signIn/StaffSignInRedirect';
import { StaffWorkspaceSignIn } from './StaffWorkspaceSignIn';

/**
 * The roles under the person's name, for example "Owner · Admin".
 *
 * @param roles - the roles the person holds
 * @param t - the "staff" translator
 * @returns the joined role names
 */
function roleLabel(roles: string[], t: (key: string) => string): string {
  return roles.map((role) => t(`roleNames.${role}`)).join(' · ');
}

/**
 * Signs this device out and goes to the public home page.
 *
 * @param navigate - React Router's navigate, to leave the admin site
 */
async function signOutAndLeave(navigate: (to: string) => unknown): Promise<void> {
  const client = await getSupabaseClient();
  if (client !== null) await signOutHere(client);
  void navigate('/');
}

/**
 * The "Skip to content" link, hidden until a keyboard user tabs onto it (WCAG 2.4.1).
 *
 * @returns the link to the page's main region
 */
function StaffSkipLink() {
  const { t } = useTranslation();
  return (
    <a
      href="#main"
      className="sr-only z-40 rounded-full bg-surface-solid px-4 py-2 focus:not-sr-only focus:absolute focus:top-2 focus:left-2"
    >
      {t('shell.skipToContent')}
    </a>
  );
}

/**
 * Renders the frame and the current staff page inside it.
 *
 * @returns the admin site's layout
 */
export function StaffLayout() {
  const { i18n } = useTranslation();
  registerStaffTranslations(i18n);
  const { t: tStaff } = useTranslation('staff');
  const navigate = useNavigate();
  const { access, isKnown, isSignedIn } = useMyStaffAccess();
  // The account's language (S1-E1-04) and its mode and look (bundle G2), on every device.
  useAccountLanguage();
  useAccountAppearance();
  // The grey start-up page from index.html goes once this frame has drawn (skeleton screens).
  useRemoveBootPlaceholder();

  // Step 1: wait until Supabase has said who is signed in, so the page never flashes.
  if (!isKnown) return null;

  // Step 2: a visitor goes to the staff sign-in page, which brings them back here after Google
  // (board S13: "Any /staff address while signed out comes here"; NEWLOOK-14).
  if (!isSignedIn) return <StaffSignInRedirect />;

  // Step 2b: a member sees the refusal page, with no staff bar at all.
  // A custom role counts as staff too (S1-E11-33, CMS-2a).
  const isStaff = access.roles.length > 0 || access.holdsCustomRole;
  if (!isStaff) return <StaffAccessRefused />;

  // Step 3: staff whose session isn't a Google Workspace sign-in are asked for one first
  // (S1-E2-07b); until then the server allows them no staff action anyway.
  if (access.workspace.isNeeded && access.workspace.domain !== null) {
    return (
      <StaffWorkspaceSignIn
        domain={access.workspace.domain}
        isConnected={access.workspace.isConnected}
      />
    );
  }

  // Step 4: staff whose 12-hour session ran out are asked to sign in again (DASH-1), instead of
  // an admin site with no area open.
  if (access.sessionEnded) return <StaffSessionEnded />;

  // Step 5: staff get the bar, the side menu with their own areas, the page and the footer.
  const menuItems = pagesForAreas(access.areas.map((area) => area.area));
  // data-area="staff" swaps in the staff colours (tokens.css): the new look by day and at night,
  // pinned whatever look the member picked (NEWLOOK-14); bg-paper paints them over the member
  // background.
  return (
    <div data-area="staff" className="flex min-h-dvh flex-col bg-paper text-ink">
      <StaffSkipLink />
      {/* The approved emblem in the tab (BRAND-1b); the phone's bars in staff colours (CALM-1). */}
      <BrandTabIcon />
      <StaffBrowserBars />
      <StaffBar
        staffName={access.handle === null ? tStaff('shell.noHandle') : `@${access.handle}`}
        roleLabel={roleLabel(access.roles, tStaff)}
        // No language menu up here: the staff footer has it (Robert, 9 Nov 2026, bundle FIX-3).
        onSignOut={() => void signOutAndLeave(navigate)}
        // Find anything, Ctrl K or Cmd K (S1-E11-43), right after the Staff tag (board S01).
        startSlot={<StaffSearchButton pages={menuItems} />}
      />
      {/* The side menu beside the page from 1024 px; above it, behind "Menu", on smaller screens. */}
      {/* Full width (board S01): the lilac menu column runs from the bar to the footer. */}
      <div className="flex w-full flex-1 flex-col lg:flex-row">
        <StaffSideMenu pages={menuItems} />
        <main id="main" tabIndex={-1} className="min-w-0 flex-1 focus:outline-none">
          {/* The unchecked safety contacts warning sits in the page column, so the lilac menu
              meets the top bar with nothing between them (board S01). */}
          <SafetyContactWarningBanner
            canSee={access.areas.some((area) => area.area === 'safety_contacts')}
          />
          {/* "Pin to menu" above a page that has a place in the menu (S1-E11-42). */}
          <StaffPinButton pages={menuItems} />
          {/* Each staff page opens at its top; Back returns to the place left (BUGS, 12 Dec 2026). */}
          <PageScrollRestoration />
          <Outlet />
        </main>
      </div>
      <StaffFooter menuItems={menuItems} />
    </div>
  );
}
