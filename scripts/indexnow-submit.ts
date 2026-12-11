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
 * search engine may not list is ever sent. With --all, every address; otherwise only those whose
 * <lastmod> is on or after --since (default: two days ago, so a missed daily run is caught up).
 * Who calls it: .github/workflows/indexnow.yml, every morning and by hand ("Run workflow").
 * What it calls: the live /sitemap.xml and its /sitemaps/<n>.xml files, then api.indexnow.org.
 * Settings: SITE_ORIGIN (default: https:// plus brandDefaults.siteDomain from src/config/brand.ts,
 * so the domain is never written here), INDEXNOW_ALL ("true" for every address), INDEXNOW_SINCE
 * (a day, YYYY-MM-DD) and DRY_RUN ("true" to only print the counts).
 * Never logged: anything about members; it prints only counts and the engine's answer codes.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { brandDefaults } from '../src/config/brand';

/** One address from the sitemap and the day it last changed (null when the sitemap gives none). */
export interface SitemapAddress {
  url: string;
  changedOn: string | null;
}

/** The most addresses IndexNow takes in one POST (indexnow.org, "Submitting set of URLs"). */
export const BATCH_SIZE = 10_000;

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
 * Keeps the addresses to send: every one with "all", otherwise those changed on or after a day.
 * An address without a day is sent only with "all", so a daily run doesn't resend it every time.
 *
 * @param addresses - the sitemap's addresses
 * @param since - the first day to send (YYYY-MM-DD), or null for every address
 * @returns the addresses to send
 */
export function addressesToSend(addresses: SitemapAddress[], since: string | null): string[] {
  if (since === null) return addresses.map((address) => address.url);
  return addresses
    .filter((address) => address.changedOn !== null && address.changedOn >= since)
    .map((address) => address.url);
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
 * The day two days before a moment, as YYYY-MM-DD (the default --since).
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
 * Errors: throws when the index or one of its files can't be read.
 */
async function readSitemap(origin: string): Promise<SitemapAddress[]> {
  const files = addressesIn(await fetchText(`${origin}/sitemap.xml`));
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
  // Step 2: the key, confirmed live, and the addresses to send.
  const key = await confirmedKey(origin);
  const urls = addressesToSend(await readSitemap(origin), since);
  console.log(
    `${urls.length} addresses to send${since === null ? ' (all)' : ` (changed since ${since})`}.`,
  );
  if (dryRun || urls.length === 0) return;
  // Step 3: one POST per batch of 10,000.
  for (const batch of batchesOf(urls)) await submitBatch(origin, key, batch);
}

// Run only when called as a script, not when the tests import this file.
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main().catch((error: unknown) => {
    console.error(error instanceof Error ? error.message : error);
    process.exit(1);
  });
}
