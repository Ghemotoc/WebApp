/**
 * The way back into the apps after Google's or Apple's sign-in page (story S1-E16-12).
 *
 * The phone normally opens the app at this address and never loads the page: an iPhone's sign-in
 * sheet closes itself here, and Android opens the app it has checked. The page is for an Android
 * phone that couldn't check the address, for example without a connection when the app was
 * installed. Its button names our app, so Android gives the answer to no other one.
 * The code in the address works once, and only together with a secret that never left the app.
 * Who calls it: functions/sign-in/app-return.ts on Cloudflare, server/pages-functions-plugin.ts locally.
 * What it calls next: server/app-return/open-app-page.ts, which draws the page.
 */
import { appIdentifier } from '../../src/config/brand';

import { openAppPage } from './open-app-page';

/** What Supabase Auth says in the address. Anything else in it is dropped. */
const answerWords = ['code', 'error', 'error_code', 'error_description'];

/**
 * Android's address for "open exactly this app with this answer"
 * (developer.chrome.com, "Android Intents with Chrome").
 *
 * @param address - the page's own address, with the answer after "?"
 * @returns the address behind the button
 */
export function androidAppAddress(address: URL): string {
  const answer = new URLSearchParams();
  for (const word of answerWords) {
    const value = address.searchParams.get(word);
    if (value !== null) answer.set(word, value);
  }
  return `intent://sign-in?${answer}#Intent;scheme=${appIdentifier};package=${appIdentifier};end`;
}

/**
 * The page.
 *
 * @param request - GET /sign-in/app-return
 * @returns the page, with a button on Android only: an iPhone has no address that names one app
 */
export function signInReturnPage(request: Request): Response {
  const isAndroid = (request.headers.get('User-Agent') ?? '').includes('Android');
  return openAppPage(request, isAndroid ? androidAppAddress(new URL(request.url)) : null);
}
