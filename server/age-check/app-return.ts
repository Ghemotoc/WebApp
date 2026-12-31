/**
 * The way back from the age check into the iPhone and Android apps (story S1-E16-21).
 *
 * The apps open the check in the phone's own browser window. When the check ends, the service sends
 * that window to /age-check/app-return, and this page opens the app again: by itself where the phone
 * allows it, and with one button where it asks for a tap first. The page needs no sign-in, reads
 * nothing and says nothing about the result, because the window isn't signed in to the website; the
 * app asks my_age_check() with the member's own session.
 * Who calls it: functions/age-check/app-return.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally; server/age-check.ts and server/age-check/stub.ts read the two addresses.
 * What it calls next: server/app-return/open-app-page.ts, which draws the page. A phone that checks
 * our addresses (S1-E16-12) opens the app instead of this page.
 */
import { appIdentifier } from '../../src/config/brand';
import { openAppPage } from '../app-return/open-app-page';

/**
 * The address that opens the app at its age check. It must stay the one the apps listen for: their
 * identifier and the word "age-check". It carries nothing, so nothing in it can be trusted or faked.
 */
export const appAgeCheckAddress = `${appIdentifier}://age-check`;

/**
 * Whether a start asks for the way back into the app. Only the exact value "app" counts; the page
 * itself is always ours, so a caller can never choose another address.
 *
 * @param request - POST /api/age-check/start; its body is read here
 * @returns true for {"from":"app"}; false for no body, another value or a body that isn't JSON
 */
export async function comesFromApp(request: Request): Promise<boolean> {
  const body: unknown = await request.json().catch(() => null);
  return typeof body === 'object' && body !== null && 'from' in body && body.from === 'app';
}

/**
 * Where the check ends.
 *
 * @param origin - our own address, such as https://site.example
 * @param isFromApp - the check was started in an app
 * @returns the page's full address
 */
export function ageCheckReturnUrl(origin: string, isFromApp: boolean): string {
  return `${origin}/age-check/${isFromApp ? 'app-return' : 'return'}`;
}

/**
 * The page.
 *
 * @param request - GET /age-check/app-return; only its language is read
 * @returns the page, in Romanian or English, never cached and hidden from search engines
 */
export function appReturnPage(request: Request): Response {
  return openAppPage(request, appAgeCheckAddress);
}
