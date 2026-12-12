/**
 * load-new-chapter: a small "new chapter just dropped" load test (Robert's pre-release checklist,
 * "Load and concurrency stress"; NEWLOOK-QA, 11 Dec 2026).
 *
 * What it does: many readers open the same published chapter at once. Each simulated reader
 * calls get_story_page() and get_chapter() through the database API, the two reads the story page
 * and the reader make first, with the public (anon) key. It reports how many reads failed and how
 * long they took (median, 95th and 99th percentile).
 *
 * Where it runs: ONLY against a local Supabase (npx supabase start). It refuses any address that
 * isn't localhost or 127.0.0.1, so it can never load the live site or staging by mistake. A laptop
 * is far weaker than the hosted database, so treat the numbers as a floor, not a forecast.
 *
 * Usage:
 *   SUPABASE_URL=http://127.0.0.1:54321 SUPABASE_ANON_KEY=... \
 *     node scripts/qa/load-new-chapter.mjs <story-slug> [readers=1000] [at-once=200]
 * (npx supabase status -o env prints both values as API_URL and ANON_KEY.)
 *
 * Exit code: 0 when every read worked and the 95th percentile stays under 1 second, 1 otherwise.
 */

/** The slowest 95th percentile that still passes, in milliseconds. */
const slowestAllowedP95 = 1000;

/**
 * Reads the settings from the environment and the command line, refusing a remote address.
 *
 * @returns the address, key, story slug, number of readers and how many run at once
 */
function readSettings() {
  const url = process.env.SUPABASE_URL ?? 'http://127.0.0.1:54321';
  const anonKey = process.env.SUPABASE_ANON_KEY ?? '';
  const [storySlug, readersText = '1000', atOnceText = '200'] = process.argv.slice(2);
  // Safety first: this script may only ever touch a database on this machine.
  const host = new URL(url).hostname;
  if (host !== 'localhost' && host !== '127.0.0.1') {
    throw new Error(`Refusing to load ${host}: this script runs only against a local Supabase.`);
  }
  if (anonKey === '') throw new Error('Set SUPABASE_ANON_KEY (npx supabase status -o env).');
  if (storySlug === undefined)
    throw new Error('Name a published story slug as the first argument.');
  return { url, anonKey, storySlug, readers: Number(readersText), atOnce: Number(atOnceText) };
}

/**
 * Calls one database function as a visitor and times it.
 *
 * @param settings - the address and key
 * @param functionName - the function, for example get_chapter
 * @param body - its arguments
 * @returns the time taken in milliseconds, whether it worked, and the answer
 */
async function callFunction(settings, functionName, body) {
  const startedAt = performance.now();
  try {
    const response = await fetch(`${settings.url}/rest/v1/rpc/${functionName}`, {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(body),
    });
    const answer = response.ok ? await response.json() : null;
    return { milliseconds: performance.now() - startedAt, worked: response.ok, answer };
  } catch {
    // A refused or dropped connection counts as a failed read; the total says how many.
    return { milliseconds: performance.now() - startedAt, worked: false, answer: null };
  }
}

/**
 * Finds the code of the story's first chapter, the way the story page lists it.
 *
 * @param settings - the address, key and slug
 * @returns the chapter code
 */
async function firstChapterCode(settings) {
  const page = await callFunction(settings, 'get_story_page', { story_slug: settings.storySlug });
  const code = page.answer?.chapters?.[0]?.code;
  if (!page.worked || typeof code !== 'string') {
    throw new Error(`No published chapter found for "${settings.storySlug}".`);
  }
  return code;
}

/**
 * One reader: opens the story page, then the chapter.
 *
 * @param settings - the address, key and slug
 * @param chapterCode - the chapter to open
 * @returns the two timed reads
 */
async function oneReader(settings, chapterCode) {
  const storyPage = await callFunction(settings, 'get_story_page', {
    story_slug: settings.storySlug,
  });
  const chapter = await callFunction(settings, 'get_chapter', {
    story_slug: settings.storySlug,
    chapter_code: chapterCode,
  });
  return [storyPage, chapter];
}

/**
 * The value below which a share of the sorted times falls.
 *
 * @param sortedTimes - the times, smallest first
 * @param share - 0.5 for the median, 0.95, 0.99
 * @returns the time in milliseconds, rounded
 */
function percentile(sortedTimes, share) {
  const index = Math.min(sortedTimes.length - 1, Math.floor(sortedTimes.length * share));
  return Math.round(sortedTimes[index] ?? 0);
}

/** Runs the readers in waves of at most atOnce, then prints the summary and sets the exit code. */
async function main() {
  const settings = readSettings();
  const chapterCode = await firstChapterCode(settings);
  const results = [];
  const startedAt = performance.now();
  // Waves keep at most atOnce readers in flight, like a burst of people tapping one notification.
  for (let started = 0; started < settings.readers; started += settings.atOnce) {
    const waveSize = Math.min(settings.atOnce, settings.readers - started);
    const wave = await Promise.all(
      Array.from({ length: waveSize }, () => oneReader(settings, chapterCode)),
    );
    results.push(...wave.flat());
  }
  const seconds = (performance.now() - startedAt) / 1000;
  const failed = results.filter((result) => !result.worked).length;
  const times = results.map((result) => result.milliseconds).sort((a, b) => a - b);
  const p95 = percentile(times, 0.95);
  console.log(
    `${settings.readers} readers (${settings.atOnce} at once), ${results.length} reads in ${seconds.toFixed(1)} s: ` +
      `${failed} failed, median ${percentile(times, 0.5)} ms, p95 ${p95} ms, p99 ${percentile(times, 0.99)} ms`,
  );
  process.exitCode = failed === 0 && p95 < slowestAllowedP95 ? 0 : 1;
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
});
