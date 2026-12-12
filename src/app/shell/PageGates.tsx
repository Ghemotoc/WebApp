/**
 * PageGates: the page inside <main>, behind the gates that can replace it (split out of
 * AppLayout by TRIAL-WALL to keep that function short).
 *
 * From the outside in: SignedOutGate (members only, TRIAL-WALL), MaintenanceGate (S1-E1-05),
 * AccountClosingGate (S1-E13-03) and WaitlistGate (WAITLIST-1), then the account notices and
 * the route's own page.
 * Before the gates, PageScrollRestoration opens each new page at its top, and
 * CarryPlaceAfterSignIn saves the place a visitor read before signing in (both BUGS, 12 Dec 2026).
 * Who uses it: AppLayout. What it calls: PageScrollRestoration, CarryPlaceAfterSignIn, the four gates, AccountNotices and
 * React Router's Outlet.
 */
import { Outlet } from 'react-router';

import { AccountClosingGate } from '@/features/account-deletion/components/AccountClosingGate';
import { MaintenanceGate } from '@/features/maintenance/components/MaintenanceGate';
import { CarryPlaceAfterSignIn } from '@/features/reading/components/CarryPlaceAfterSignIn';
import { SignedOutGate } from '@/features/trial/components/SignedOutGate';
import { WaitlistGate } from '@/features/waitlist/components/WaitlistGate';

import { AccountNotices } from './AccountNotices';
import { PageScrollRestoration } from './PageScrollRestoration';

/**
 * Renders the route's page behind its gates.
 *
 * @returns the gates around the account notices and the page
 */
export function PageGates() {
  return (
    <>
      {/* Each new page opens at its top; Back returns to the place left (BUGS, 12 Dec 2026).
          It sits outside the gates, so it works whichever page a gate shows. */}
      <PageScrollRestoration />
      {/* A chapter read before signing in goes into the Library after it (BUGS, 12 Dec 2026). */}
      <CarryPlaceAfterSignIn />
      {/* While the site is for members only, signed-out visitors see only the home page and Read (TRIAL-WALL). */}
      <SignedOutGate>
        {/* While maintenance mode is on, the maintenance page replaces all of this (S1-E1-05). */}
        <MaintenanceGate>
          {/* While the account waits to be deleted, the closing page replaces the rest (S1-E13-03). */}
          <AccountClosingGate>
            {/* While the person waits on the list, the holding page replaces the rest (WAITLIST-1). */}
            <WaitlistGate>
              {/* The account notices: Terms, country, username, age check, consent, sanctions. */}
              <AccountNotices />
              <Outlet />
            </WaitlistGate>
          </AccountClosingGate>
        </MaintenanceGate>
      </SignedOutGate>
    </>
  );
}
