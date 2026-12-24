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
 * What it calls next: nothing.
 */
import { appIdentifier } from '../../src/config/brand';
import englishAccount from '../../src/locales/en/account.json';
import romanianAccount from '../../src/locales/ro/account.json';
import { writtenLanguages } from '../../src/schemas/interfaceLanguages';
import { likelyLanguageOf } from '../start-data';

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

/** The look: the main colors of src/styles/tokens.css, by day and at night, with system fonts. */
const pageStyle = `
:root{color-scheme:light dark}
body{margin:0;background:#fff;color:#33283a;font:400 15px/24px system-ui,sans-serif}
main{box-sizing:border-box;min-height:100vh;max-width:332px;margin:0 auto;padding:16px;display:flex;flex-direction:column;justify-content:center;text-align:center}
h1{margin:0 0 8px;color:#2a0e33;font:600 24px/30px Georgia,serif}
p{margin:0 0 20px}
a{display:flex;align-items:center;justify-content:center;min-height:44px;padding:0 20px;border-radius:12px;background:#ca064b;color:#fff;font-weight:600;text-decoration:none}
a:focus-visible{outline:2px solid #2a0e33;outline-offset:2px}
@media (prefers-color-scheme:dark){body{background:#0e0e10;color:#fff}h1{color:#fff}a:focus-visible{outline-color:#fff}}`;

/**
 * The page.
 *
 * @param request - GET /age-check/app-return; only its language is read
 * @returns the page, in Romanian or English, never cached and hidden from search engines
 */
export function appReturnPage(request: Request): Response {
  const isRomanian = likelyLanguageOf(request, writtenLanguages) === 'ro';
  const texts = (isRomanian ? romanianAccount : englishAccount).ageCheck.appReturn;
  // The refresh opens the app without a tap; a phone that doesn't allow it leaves the button.
  const html = `<!doctype html>
<html lang="${isRomanian ? 'ro' : 'en'}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<meta http-equiv="refresh" content="0;url=${appAgeCheckAddress}">
<title>${texts.heading}</title><style>${pageStyle}</style></head>
<body><main><h1>${texts.heading}</h1><p>${texts.body}</p><a href="${appAgeCheckAddress}">${texts.action}</a></main></body></html>`;
  return new Response(html, {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Robots-Tag': 'noindex',
      Vary: 'Accept-Language',
    },
  });
}
