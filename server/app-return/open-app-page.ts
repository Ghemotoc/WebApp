/**
 * The small page that opens the iPhone or Android app again (stories S1-E16-21 and S1-E16-12).
 *
 * Who calls it: server/age-check/app-return.ts after an age check and
 * server/app-return/sign-in-return.ts after Google's or Apple's sign-in page.
 * What it calls next: nothing. It has no script and needs no sign-in.
 */
import englishAccount from '../../src/locales/en/account.json';
import romanianAccount from '../../src/locales/ro/account.json';
import { writtenLanguages } from '../../src/schemas/interfaceLanguages';
import { likelyLanguageOf } from '../start-data';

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

/** [text] as it may stand inside an HTML attribute. */
function forAttribute(text: string): string {
  return text.replaceAll('&', '&amp;').replaceAll('"', '&quot;').replaceAll('<', '&lt;');
}

/**
 * Draws the page.
 *
 * @param request - only its language is read
 * @param appAddress - the address that opens the app, or null when this phone has none: the page
 *   then has no button
 * @returns the page, in Romanian or English, never cached and hidden from search engines
 */
export function openAppPage(request: Request, appAddress: string | null): Response {
  const isRomanian = likelyLanguageOf(request, writtenLanguages) === 'ro';
  const texts = (isRomanian ? romanianAccount : englishAccount).ageCheck.appReturn;
  const address = appAddress === null ? null : forAttribute(appAddress);
  // The refresh opens the app without a tap; a phone that doesn't allow it leaves the button.
  const refresh =
    address === null ? '' : `<meta http-equiv="refresh" content="0;url=${address}">\n`;
  const button = address === null ? '' : `<a href="${address}">${texts.action}</a>`;
  const html = `<!doctype html>
<html lang="${isRomanian ? 'ro' : 'en'}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
${refresh}<title>${texts.heading}</title><style>${pageStyle}</style></head>
<body><main><h1>${texts.heading}</h1><p>${texts.body}</p>${button}</main></body></html>`;
  return new Response(html, {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Robots-Tag': 'noindex',
      Vary: 'Accept-Language, User-Agent',
    },
  });
}
