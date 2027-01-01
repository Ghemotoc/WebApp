/**
 * The one list of texts that only staff read (S1-E18-01; the list itself comes from APPS-2b and
 * APPS-2e).
 *
 * Why it matters: staff never reach an app (Robert, 1 Dec 2026), and staff pages stay in English
 * and Romanian when the site opens in more languages (Robert, 23 Dec 2026). settings.json is one of
 * them, although its name doesn't say so: it holds Staff › Settings.
 * Who calls it: scripts/contracts/app-texts.ts (leaves these texts out of the apps) and
 * scripts/check-i18n-keys.ts (doesn't ask a new language for them). It calls nothing.
 */

/** Locale files that only staff pages use. */
export const staffFiles: readonly string[] = [
  'forumsAdmin',
  'guidesAdmin',
  'moderation',
  'settings',
  'sponsors',
  'staff',
  'tagsAdmin',
  'websiteAdmin',
];

/**
 * Staff parts of member locale files that a staff key alone doesn't catch (APPS-2e): the staff
 * data request pages, the staff side of the Writers' hub, and the maintenance page's staff
 * sign-in, which no app offers because staff can't sign in to an app (Robert, 1 Dec 2026). The
 * page builder, the waiting list's alert email and the staff sign-in page's head came with S1-E18-01.
 * The ready words that staff can start a message to a member from came with S1-E10-41.
 * Each is a file name and key path.
 */
export const staffKeyPaths: readonly string[] = [
  'common.maintenance.staffLine',
  'common.maintenance.staffSignIn',
  'dataRequests.bannedCount',
  'dataRequests.copy',
  'dataRequests.deletion',
  'dataRequests.failures',
  'dataRequests.new',
  'dataRequests.page',
  'dataRequests.waitingCopies',
  'email.waitlistAlert',
  'hub.hubStaff',
  'landingPages.copy',
  'landingPages.editor',
  'landingPages.families',
  'landingPages.kindHints',
  'landingPages.kinds',
  'landingPages.languages',
  'landingPages.layouts',
  'landingPages.list',
  'landingPages.picture',
  'landingPages.types',
  'pageHeads.staffSignIn',
  'teamMessage.ready',
];

/**
 * Texts that members read although a key says "staff": the notifications filter for messages from
 * the team, the staff badge on a forum post and two lines that tell a member what staff do. The
 * apps don't show these texts yet, so only the language check asks for them.
 */
export const memberKeyPaths: readonly string[] = [
  'ads.house.staff.action',
  'auth.socialReturn.refused.staff',
  'forums.staff',
  'notifications.filters.staff',
];

/**
 * Says whether a key belongs to staff and must be dropped from the apps.
 *
 * @param key one key from a locale file.
 * @returns true for `staff` and for keys starting with `admin`.
 */
export function isStaffKey(key: string): boolean {
  return key === 'staff' || key.startsWith('admin');
}

/**
 * Says whether a path is one of the listed parts, or sits under one.
 *
 * @param path the file name and the keys leading to the text.
 * @param parts the listed parts, as "file.key".
 * @returns true when it is
 */
function isUnder(path: readonly string[], parts: readonly string[]): boolean {
  const dotted = path.join('.');
  return parts.some((part) => dotted === part || dotted.startsWith(`${part}.`));
}

/**
 * Says whether a text belongs to staff: one of its keys is a staff key, or it sits under one
 * of the staff parts listed in `staffKeyPaths`.
 *
 * @param path the file name and the keys leading to the text.
 * @returns true when the text must stay out of the apps.
 */
export function isStaffPath(path: readonly string[]): boolean {
  return path.slice(1).some(isStaffKey) || isUnder(path, staffKeyPaths);
}

/**
 * Says whether only staff read a text, so a new language doesn't need it (S1-E18-01).
 *
 * @param path the file name and the keys leading to the text.
 * @returns true for a staff text; false for the few that members read (`memberKeyPaths`)
 */
export function isReadByStaffOnly(path: readonly string[]): boolean {
  return isStaffPath(path) && !isUnder(path, memberKeyPaths);
}
