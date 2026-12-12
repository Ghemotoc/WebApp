/**
 * SignInRedirect: sends a visitor who isn't logged in from a members-only page straight to the
 * log-in page, which brings them back once they have logged in (Robert, 12 Dec 2026, 16:21 to
 * 16:36 UTC: /write/new used to show only "Log in to start a story." to a visitor).
 *
 * What it does: it reads the page's own address (path, query and #part) and replaces it in the
 * history with /sign-in?next=<that address>, so the Back button doesn't bounce the visitor between
 * the two pages. SignInPage reads `next` through pathAfterSignIn (lib/nextPath.ts), which accepts
 * only a path on this site, so the address can't be used to send anyone elsewhere.
 * Who shows it: members-only pages once they know nobody is logged in: Write (YourWritingPage),
 * New story, the chapter editor, Manage chapters, Story settings, Comments on the writer's
 * chapters and Settings. Pages with a visitor version of their own (the Library's join prompt)
 * keep it instead.
 * What it calls: React Router's Navigate and useLocation, and signInPathFor (lib/nextPath.ts).
 */
import { Navigate, useLocation } from 'react-router';
import { signInPathFor } from '@/features/auth/lib/nextPath';

/**
 * Sends the visitor to the log-in page.
 *
 * @returns a redirect that replaces this page in the history
 */
export function SignInRedirect() {
  // Step 1: the address of the page the visitor asked for, so log-in can come back to it.
  const location = useLocation();
  const returnPath = `${location.pathname}${location.search}${location.hash}`;
  // Step 2: replace this page with the log-in page (Back goes to where they were before).
  return <Navigate to={signInPathFor(returnPath)} replace />;
}
