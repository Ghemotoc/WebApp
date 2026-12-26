/**
 * Tells Bing (and the other IndexNow search engines: Yandex, Seznam, Naver) about the site's
 * addresses, so they don't wait to find them by crawling (bundle INDEXNOW-1; Robert, 11 Dec 2026:
 * "Yes, let's add IndexNow").
 *
 * Why: Bing Webmaster Tools (11 Dec 2026) had read the sitemap's 50,500 addresses but indexed none,
 * and didn't know /discover at all. IndexNow is the free, open way to hand a search engine a list
 * of new or changed addresses: one POST of up to 10,000 addresses to api.indexnow.org, which shares
 * it with every engine that takes part. Google doesn't take part; it keeps reading the sitemap.
 * How the engines trust us: public/indexnow-key.txt holds a key, served at /indexnow-key.txt. Each
 * POST names the key and that file; an engine fetches the file and checks the two match. The key is
 * public by design (it only proves the list comes from someone who can put files on the site).
 * Which addresses: exactly the sitemap's (server/sitemap.ts, sitemap_entries()), so nothing a
 * search engine may not list is ever sent. With INDEXNOW_ALL, every address; otherwise those whose
 * <lastmod> is on or after INDEXNOW_SINCE (default: two days ago, so missed runs are caught up).
 * Each address goes once per change: the sent log (INDEXNOW_SENT_LOG, kept between runs by the
 * workflow's cache) remembers what was sent with which day, so hourly runs send only new changes.
 * How many (S1-E1-23): at most MOST_ADDRESSES_A_RUN a run, the newest changes first. Each address
 * brings visits from several engines, and every such visit uses one of the page functions' daily
 * answers. The rest wait for the next run; after two days they are left to the sitemap.
 * Who calls it: .github/workflows/indexnow.yml, every hour and by hand ("Run workflow").
 * What it calls: the live /sitemap.xml and its /sitemaps/<n>.xml files, then api.indexnow.org.
 * Settings: SITE_ORIGIN (default: https:// plus brandDefaults.siteDomain from src/config/brand.ts,
 * so the domain is never written here), INDEXNOW_ALL ("true" for every address), INDEXNOW_SINCE
 * (a day, YYYY-MM-DD), INDEXNOW_SENT_LOG (the sent log's path; none means no memory between
 * runs) and DRY_RUN ("true" to only print the counts).
 * Never logged: anything about members; it prints only counts and the engine's answer codes.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { brandDefaults } from '../src/config/brand';

/** One address from the sitemap and the day it last changed (null when the sitemap gives none). */
export interface SitemapAddress {
  url: string;
  changedOn: string | null;
}

/** The most addresses IndexNow takes in one POST (indexnow.org, "Submitting set of URLs"). */
export const BATCH_SIZE = 10_000;

/**
 * The most addresses one regular run sends (S1-E1-23). GitHub starts the hourly job about five
 * times a day, so this is about 5,000 addresses a day. A full run by hand has no such limit.
 */
export const MOST_ADDRESSES_A_RUN = 1_000;

/** Where IndexNow shares a list with every engine that takes part. */
const INDEXNOW_ENDPOINT = 'https://api.indexnow.org/indexnow';

/** The key file's address on the site; the same file as public/indexnow-key.txt. */
export const KEY_FILE_PATH = '/indexnow-key.txt';

/**
 * Reads every <loc> in a sitemap or sitemap index, with its <lastmod> when it has one.
 *
 * @param xml - the file's text
 * @returns the addresses in the order the file lists them
 */
export function addressesIn(xml: string): SitemapAddress[] {
  // Step 1: each <url> or <sitemap> entry; both hold one <loc> and maybe one <lastmod>.
  const entries = xml.match(/<(url|sitemap)>[\s\S]*?<\/\1>/g) ?? [];
  const addresses: SitemapAddress[] = [];
  for (const entry of entries) {
    // Step 2: the address (the sitemap escapes "&" as "&amp;") and its day.
    const location = /<loc>([^<]+)<\/loc>/.exec(entry)?.[1];
    if (location === undefined) continue;
    const changedOn = /<lastmod>(\d{4}-\d{2}-\d{2})/.exec(entry)?.[1] ?? null;
    addresses.push({ url: location.trim().replaceAll('&amp;', '&'), changedOn });
  }
  return addresses;
}

/**
 * Reads the files a sitemap index names, and stops when it names none (S1-E1-23).
 *
 * Why: when the page functions are down, the plain start page answers /sitemap.xml with 200. Going
 * on would write an empty sent log, and the next run would send every address again.
 *
 * @param xml - what /sitemap.xml answered
 * @returns the files, at least one
 * Errors: throws when the answer names no file.
 */
export function filesInIndex(xml: string): SitemapAddress[] {
  const files = addressesIn(xml);
  if (files.length === 0) throw new Error('The sitemap index names no file; nothing was sent');
  return files;
}

/**
 * Keeps the addresses to send: every one with "all", otherwise those changed on or after a day.
 * An address without a day is sent only with "all", so a regular run doesn't resend it every time.
 *
 * @param addresses - the sitemap's addresses
 * @param since - the first day to send (YYYY-MM-DD), or null for every address
 * @returns the addresses to send, with their days
 */
export function addressesToSend(
  addresses: SitemapAddress[],
  since: string | null,
): SitemapAddress[] {
  if (since === null) return addresses;
  return addresses.filter((address) => address.changedOn !== null && address.changedOn >= since);
}

/**
 * One line of the sent log: the address and the day it had changed when it was sent. A page that
 * changes again gets a new day in the sitemap, so it is sent again; one that hasn't is not.
 *
 * @param address - the address
 * @returns the log line
 */
export function sentLogLine(address: SitemapAddress): string {
  return `${address.changedOn ?? '-'} ${address.url}`;
}

/**
 * Leaves out the addresses an earlier run already sent with the same day (Robert, 11 Dec 2026:
 * IndexNow every hour). The sitemap's days have no hours, so without this an hourly run would send
 * the same pages 24 times a day, and the engines may count that as spam.
 *
 * @param addresses - the addresses due
 * @param sentLines - the sent log's lines from earlier runs
 * @returns the addresses not sent yet
 */
export function notYetSent(addresses: SitemapAddress[], sentLines: Set<string>): SitemapAddress[] {
  return addresses.filter((address) => !sentLines.has(sentLogLine(address)));
}

/**
 * Keeps the newest changes, up to a number, so one run never sends the engines tens of thousands of
 * addresses at once (S1-E1-23).
 *
 * @param addresses - the addresses no earlier run sent
 * @param most - how many to keep
 * @returns the addresses with the latest days, in the sitemap's order within one day
 */
export function newestFirst(addresses: SitemapAddress[], most: number): SitemapAddress[] {
  // Days are written YYYY-MM-DD, so comparing the words compares the days.
  const byDay = [...addresses].sort((first, second) =>
    (second.changedOn ?? '').localeCompare(first.changedOn ?? ''),
  );
  return byDay.slice(0, most);
}

/**
 * The addresses the sent log must remember after a run: those an earlier run sent that are still in
 * the window, plus this run's. An address that had to wait stays out, so the next run finds it.
 *
 * @param due - every address in this run's window
 * @param sentLines - the sent log's lines from earlier runs
 * @param sentNow - the addresses this run sent
 * @returns the addresses to write in the log
 */
export function addressesToRemember(
  due: SitemapAddress[],
  sentLines: Set<string>,
  sentNow: SitemapAddress[],
): SitemapAddress[] {
  const sentEarlier = due.filter((address) => sentLines.has(sentLogLine(address)));
  return [...sentEarlier, ...sentNow];
}

/**
 * Reads the sent log, kept between runs by the workflow's cache.
 *
 * @param path - the log's path, or "" for none
 * @returns its lines (none when there is no log yet)
 */
function readSentLog(path: string): Set<string> {
  if (path === '' || !existsSync(path)) return new Set();
  return new Set(
    readFileSync(path, 'utf8')
      .split('\n')
      .filter((line) => line !== ''),
  );
}

/**
 * Writes the sent log back.
 *
 * @param path - the log's path, or "" for none
 * @param sent - the addresses to remember (addressesToRemember())
 */
function writeSentLog(path: string, sent: SitemapAddress[]): void {
  if (path === '') return;
  writeFileSync(path, `${sent.map(sentLogLine).join('\n')}\n`);
}

/**
 * Splits a list into batches of at most BATCH_SIZE.
 *
 * @param urls - the addresses
 * @returns the batches, in order
 */
export function batchesOf(urls: string[]): string[][] {
  const batches: string[][] = [];
  for (let start = 0; start < urls.length; start += BATCH_SIZE) {
    batches.push(urls.slice(start, start + BATCH_SIZE));
  }
  return batches;
}

/**
 * The day two days before a moment, as YYYY-MM-DD (the default INDEXNOW_SINCE).
 *
 * @param now - the moment the run starts
 * @returns the day
 */
export function twoDaysBefore(now: Date): string {
  const day = new Date(now.getTime() - 2 * 24 * 60 * 60 * 1000);
  return day.toISOString().slice(0, 10);
}

/**
 * Fetches one text file, failing loudly when the site doesn't answer with it.
 *
 * @param url - the file's address
 * @returns its text
 * Errors: throws when the answer isn't 200.
 */
async function fetchText(url: string): Promise<string> {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} answered ${response.status}`);
  return response.text();
}

/**
 * Reads every address the live sitemap lists, through the sitemap index.
 *
 * @param origin - the site's origin
 * @returns the addresses with their days
 * Errors: throws when the index or one of its files can't be read, or when the index names no file.
 */
async function readSitemap(origin: string): Promise<SitemapAddress[]> {
  const files = filesInIndex(await fetchText(`${origin}/sitemap.xml`));
  const addresses: SitemapAddress[] = [];
  for (const file of files) addresses.push(...addressesIn(await fetchText(file.url)));
  return addresses;
}

/**
 * Sends one batch to IndexNow.
 *
 * @param origin - the site's origin
 * @param key - the key in public/indexnow-key.txt
 * @param urls - at most BATCH_SIZE addresses on that site
 * Errors: throws on any answer but 200 (accepted) or 202 (accepted, key check pending).
 */
async function submitBatch(origin: string, key: string, urls: string[]): Promise<void> {
  const response = await fetch(INDEXNOW_ENDPOINT, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
    body: JSON.stringify({
      host: new URL(origin).hostname,
      key,
      keyLocation: `${origin}${KEY_FILE_PATH}`,
      urlList: urls,
    }),
  });
  console.log(`IndexNow answered ${response.status} for ${urls.length} addresses.`);
  if (response.status !== 200 && response.status !== 202) {
    throw new Error(`IndexNow refused the batch (${response.status}): ${await response.text()}`);
  }
}

/**
 * Reads the key from public/indexnow-key.txt and checks the live site serves the same one, so a
 * run never sends a key the engines can't confirm.
 *
 * @param origin - the site's origin
 * @returns the key
 * Errors: throws when the file is malformed or the live key differs.
 */
async function confirmedKey(origin: string): Promise<string> {
  const keyPath = fileURLToPath(new URL('../public/indexnow-key.txt', import.meta.url));
  const key = readFileSync(keyPath, 'utf8').trim();
  if (!/^[a-zA-Z0-9-]{8,128}$/.test(key)) throw new Error('public/indexnow-key.txt is malformed');
  const liveKey = (await fetchText(`${origin}${KEY_FILE_PATH}`)).trim();
  if (liveKey !== key) throw new Error(`${KEY_FILE_PATH} on the live site holds another key`);
  return key;
}

/**
 * Runs the submission with the settings from the environment.
 *
 * Errors: throws (and the workflow fails) when the site or IndexNow can't be reached.
 */
async function main(): Promise<void> {
  // Step 1: the settings.
  const origin = (process.env.SITE_ORIGIN || `https://${brandDefaults.siteDomain}`).replace(
    /\/$/,
    '',
  );
  const since =
    process.env.INDEXNOW_ALL === 'true'
      ? null
      : process.env.INDEXNOW_SINCE || twoDaysBefore(new Date());
  const dryRun = process.env.DRY_RUN === 'true';
  const sentLogPath = process.env.INDEXNOW_SENT_LOG ?? '';
  // Step 2: the key, confirmed live, and the addresses due that no earlier run sent.
  const key = await confirmedKey(origin);
  const due = addressesToSend(await readSitemap(origin), since);
  const sentLines = readSentLog(sentLogPath);
  const waiting = notYetSent(due, sentLines);
  // Step 3: a regular run sends only the newest; a full run by hand sends every address.
  const sending = since === null ? waiting : newestFirst(waiting, MOST_ADDRESSES_A_RUN);
  console.log(
    `${sending.length} of ${waiting.length} new addresses to send; ${due.length}${since === null ? ' in the sitemap' : ` changed since ${since}`}.`,
  );
  if (dryRun) return;
  // Step 4: one POST per batch of 10,000, then the log, so a failed run sends them again.
  const urls = sending.map((address) => address.url);
  for (const batch of batchesOf(urls)) await submitBatch(origin, key, batch);
  writeSentLog(sentLogPath, addressesToRemember(due, sentLines, sending));
}

// Run only when called as a script, not when the tests import this file.
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main().catch((error: unknown) => {
    console.error(error instanceof Error ? error.message : error);
    process.exit(1);
  });
}
