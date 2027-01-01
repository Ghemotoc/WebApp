/**
 * plainPageStarts: the pages that live only at a plain address, with no copy under a language
 * (S1-E1-13). The server uses it to forward "/ro/search" to "/search" instead of showing "Page not
 * found".
 *
 * Who calls it: plainPageForward() in server/missing-page.ts. It calls nothing.
 * src/app/plainPageStarts.test.ts compares it with the router, so a new page can't be forgotten.
 */

/**
 * The first part of each such address ("legal" for "/legal/terms"). Read, Together's forums and
 * Contact are here too: they have a Romanian address, but not a Swedish one. The website's own
 * pages (home, help, guides, c) are not: they have an address in each language, so a missing one
 * is really missing.
 */
export const plainPageStarts: ReadonlySet<string> = new Set([
  'about',
  'account-closing',
  'account-copy',
  'account-deleted',
  'age-check',
  'auth',
  'authors',
  'canva',
  'certificates',
  'character-last-names',
  'character-names',
  'class',
  'classics',
  'contact',
  'data-request',
  'delete-account',
  'design',
  'discover',
  'finish-account',
  'forgot-password',
  'forums',
  'hub',
  'inbox',
  'join',
  'legal',
  'library',
  'messages',
  'moderator-mail',
  'my-reports',
  'notifications',
  'parent-consent',
  'plan',
  'prompts',
  'report',
  'reset-password',
  'resources',
  's',
  'search',
  'series',
  'settings',
  'setup',
  'sign-in',
  'sign-up',
  'spaces',
  'staff',
  'support',
  'teacher-check',
  'u',
  'unsubscribe',
  'verify',
  'write',
]);
