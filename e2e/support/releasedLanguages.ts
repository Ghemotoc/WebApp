/**
 * The languages that a release opened (story S1-E18-22), closed and opened again around the e2e tests.
 *
 * Who calls it: global-setup.ts and global-teardown.ts, around the whole suite, and
 * e2e/languages-open.spec.ts, which needs every one of them open.
 * How: the list travels in an environment variable, because Playwright's workers get a copy of the
 * environment that global-setup.ts leaves. The local database only.
 * What it calls: runSql (e2e/support/database.ts).
 */
import { runSql } from './database';

/** The environment variable that holds the codes, such as "da,nb,sv". */
const releasedLanguagesVariable = 'E2E_RELEASED_LANGUAGES';

/** Notes which languages besides English and Romanian are open before the first test. */
export function rememberReleasedLanguages(): void {
  process.env[releasedLanguagesVariable] = runSql(`
    select coalesce(string_agg(code, ',' order by code), '') from public.languages
    where is_interface and status = 'open' and code not in ('en', 'ro');`);
}

/**
 * The languages that were open before the first test, besides English and Romanian.
 *
 * @returns their codes in the order of the alphabet, such as ["da", "nb", "sv"]
 */
export function releasedLanguages(): string[] {
  return (process.env[releasedLanguagesVariable] ?? '').split(',').filter((code) => code !== '');
}

/**
 * Sets the released languages and the switch that came with them, then rebuilds the sitemap's copy.
 *
 * @param status - open as the release left them, or closed for the specs about something else
 */
function setReleasedLanguages(status: 'open' | 'closed'): void {
  const codes = releasedLanguages();
  if (codes.length === 0) return;
  // The codes come from the database's own list, never from outside.
  const codeList = codes.map((code) => `'${code}'`).join(', ');
  runSql(`
    update public.languages set status = '${status}' where code in (${codeList});
    update public.feature_flags set is_enabled = ${status === 'open'} where key = 'reports_read_in_firefox';
    select public.refresh_sitemap_rows();`);
}

/** Closes the released languages and turns off the setting that staff read reports in Firefox. */
export function closeReleasedLanguages(): void {
  setReleasedLanguages('closed');
}

/** Opens the released languages again and turns that setting on, as the release left them. */
export function openReleasedLanguages(): void {
  setReleasedLanguages('open');
}
