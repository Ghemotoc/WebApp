/**
 * The pages a signed-out visitor can still open while the members_only flag is on (TRIAL-WALL;
 * Robert, 23 Nov 2026: "If I'm not logged in, I should only be able to see the main page where
 * it says get in").
 *
 * Who calls it: components/SignedOutGate.tsx.
 * Why these: the home page with "Log in"; signing in, signing up, invite links, the email
 * links' landing page and a new password, so a member can get in; the Legal centre, Contact us
 * and the public report form, the contact points the DSA asks to keep reachable (art. 11, 12
 * and 16), as the maintenance page and the computers-only gate keep them open; and the links a
 * person opens from an email without an account (unsubscribe, a parent's answer, a teacher's
 * school email, checking a certificate) and the "not open in your country" pages.
 * Read stays open as a shop window (Robert, 23 Nov 2026, 10:50 UTC: "we can have read ... similar
 * to how Facebook or Reddit have it. You can see a preview, but then you have to sign in or sign
 * up"): Discover and its lists, a story's page and a chapter, where get_chapter() sends a
 * signed-out visitor only the short preview and the sign-in prompt. Profiles and public reading
 * lists open too (GROWTH-3; Robert, 26 Nov 2026, 15:13 UTC: "Profile for adults, read lists,
 * categories, writers, chapters. Yes."), so search engines can reach them: each still shows only
 * what its owner lets everyone see (profile_is_open_to(), reading_list_is_visible()), and an
 * under-18's profile tells search engines not to list it (server/profile-head.ts). Together's
 * forums and threads open too, with a space's own page (GROWTH-4; Robert, 26 Nov 2026, 19:45 UTC:
 * "after the 2nd reply to the poster they need to log in to read the rest"): forum_thread() sends
 * a visitor the opening post and 2 replies, space_may_read() keeps classes and members' spaces
 * closed, and a space that isn't fully public tells search engines not to list it
 * (server/space-head.ts). A space's tools, "Start a space", the rest of the Library, search and the
 * rest stay closed.
 */
import { pagePathOf } from '@/lib/websitePlace';

/** The start of every address that stays open to a signed-out visitor. */
const openPathPrefixes = [
  '/sign-in',
  '/sign-up',
  '/join',
  '/auth/',
  '/forgot-password',
  '/reset-password',
  '/legal',
  '/contact',
  '/report',
  '/unsubscribe',
  '/parent-consent',
  '/data-request/parent',
  // A banned person downloads a copy of the data from the link in our email (S1-E13-10).
  '/account-copy',
  // Delete now ends signed out, on Account deleted (S1-E13-16).
  '/account-deleted',
  '/teacher-check/confirm',
  '/verify',
  // Read: Discover, its See all lists, and a story's page and chapters (the preview only).
  '/discover',
  '/s/',
  // The pages of classic writers (S1-E5-17).
  '/authors/',
  // The names for characters (S1-E3-28, S1-E3-34).
  '/character-names',
  '/character-last-names',
  // GROWTH-3: profiles (with their stories, bookshelves and library when shared) and one public
  // reading list.
  '/u/',
  '/library/lists/',
  // GROWTH-4: the forums, their threads and forum search (posts only from what visitors may read).
  '/forums',
  // S1-E11-107: the writing prompts and the stories from them, each story as Read shows it.
  '/prompts',
];

/**
 * The spaces list and one space's own page ("/spaces", "/spaces/cercul"), but not "Start a space"
 * or a space's tools below its page (GROWTH-4).
 */
const openSpacePage = /^\/spaces(\/(?!new$)[^/]+)?\/?$/;

/**
 * Says whether a signed-out visitor may open this page while the site is for members only.
 *
 * @param pathname - the address's path, with or without its country and language
 * @returns true for the home page, the pages above, Read and a space's own page
 */
export function isOpenSignedOut(pathname: string): boolean {
  const pagePath = pagePathOf(pathname);
  // The home page, at "/" or at its country and language ("/ro/ro").
  if (pagePath === '/') return true;
  if (openSpacePage.test(pagePath)) return true;
  return openPathPrefixes.some((prefix) => pagePath.startsWith(prefix));
}
