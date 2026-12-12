/**
 * StaffSignInRedirect: sends a signed-out visitor at any /staff address to the staff sign-in page
 * (board S13-StaffSignIn, NEWLOOK-14: "Any /staff address while signed out comes here").
 *
 * Who uses it: StaffLayout, in place of the staff frame, when nobody is signed in.
 * What it calls: rememberStaffReturn() (auth/api/staffSignIn.ts), so signing in with Google comes
 * back to the address asked for (socialReturn.ts case 3c), then the router's Navigate.
 */
import { Navigate, useLocation } from 'react-router';

import { rememberStaffReturn, staffSignInPath } from '@/features/auth/api/staffSignIn';

/**
 * Keeps the address and goes to the sign-in page.
 *
 * @returns a replace navigation to /staff/sign-in, so Back doesn't loop through the staff page
 */
export function StaffSignInRedirect() {
  const location = useLocation();
  // Step 1: keep the staff address asked for, with its query (a filter, a tier).
  rememberStaffReturn(`${location.pathname}${location.search}`);
  // Step 2: go to the sign-in page in place of this address.
  return <Navigate to={staffSignInPath} replace />;
}
