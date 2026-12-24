/**
 * Runs once before the whole e2e suite: starts it with English and Romanian as the only open languages
 * and the Translate button off, whatever the releases opened (story S1-E18-22).
 *
 * Why: the site opened in eight more languages, but most specs are about something else and count on a
 * menu, forms and addresses in two languages. The specs about a language open what they need themselves
 * and close it again. What a visitor gets with every language open is e2e/languages-open.spec.ts.
 * Who calls it: Playwright, through `globalSetup` in playwright.config.ts, before the first test.
 * What it calls: closeReleasedLanguages (e2e/support/releasedLanguages.ts). global-teardown.ts opens
 * the same languages again at the end.
 */
import { closeReleasedLanguages, rememberReleasedLanguages } from './releasedLanguages';

/**
 * Remembers which languages the migrations opened, then closes them for the suite.
 *
 * @returns nothing; throws if the local database can't be reached
 */
export default function globalSetup(): void {
  rememberReleasedLanguages();
  closeReleasedLanguages();
}
