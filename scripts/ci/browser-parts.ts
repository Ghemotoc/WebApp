/**
 * Splits the browser tests into parts that take about the same time (story S1-E1-28).
 *
 * Who calls it: the "e2e-shards" job in .github/workflows/ci.yml, once on each machine, as
 * `npx tsx scripts/ci/browser-parts.ts 3 10` for part 3 of 10; and browser-parts.test.ts.
 * What it reads: every e2e/*.spec.ts file in the repository, and browser-test-seconds.json, which
 * holds how many seconds each file took in CI on 1 January 2027.
 * What it prints: the files of that part, one on each line, for Playwright to run.
 *
 * Playwright's own --shard gives each machine the same number of tests. Some files take ten times
 * as long as others, so one machine was done after 29 minutes and another after 47. Here the
 * longest file goes first, each time to the part with the least work so far.
 *
 * A new test file needs nothing: it counts as an average file until somebody measures again. To do
 * that, add up the times in the logs of one green run and replace the numbers in the JSON file.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

/** Seconds for a file that nobody has measured yet: the average of the measured ones. */
const secondsForNewFile = 30;

/** One machine's work: the files it runs and how long they take together. */
export interface BrowserPart {
  files: string[];
  seconds: number;
}

/**
 * Shares the test files out.
 *
 * @param files every test file, as "e2e/name.spec.ts"
 * @param measuredSeconds how long each file took, by its name
 * @param partCount how many machines there are
 * @returns one entry for each machine; every file is in exactly one of them
 */
export function splitIntoParts(
  files: readonly string[],
  measuredSeconds: Readonly<Record<string, number>>,
  partCount: number,
): BrowserPart[] {
  const parts: BrowserPart[] = Array.from({ length: partCount }, () => ({ files: [], seconds: 0 }));
  const secondsOf = (file: string): number => measuredSeconds[file] ?? secondsForNewFile;

  // Step 1: the longest file first. Files that take equally long go by name, so every machine
  // works out the same list.
  const longestFirst = [...files].sort(
    (first, second) => secondsOf(second) - secondsOf(first) || (first < second ? -1 : 1),
  );

  // Step 2: each file goes to the part with the least work so far.
  for (const file of longestFirst) {
    const leastBusy = parts.reduce((least, part) => (part.seconds < least.seconds ? part : least));
    leastBusy.files.push(file);
    leastBusy.seconds += secondsOf(file);
  }
  return parts;
}

/** Every browser test file in the repository, as "e2e/name.spec.ts". */
export function browserTestFiles(): string[] {
  const names = readdirSync(new URL('../../e2e/', import.meta.url), { recursive: true });
  return names
    .map((name) => `e2e/${String(name)}`)
    .filter((name) => name.endsWith('.spec.ts'))
    .sort();
}

/** How many seconds each file took the last time somebody measured. */
export function readMeasuredSeconds(): Record<string, number> {
  const text = readFileSync(new URL('./browser-test-seconds.json', import.meta.url), 'utf8');
  return JSON.parse(text) as Record<string, number>;
}

/**
 * Reads which part is wanted from the command line.
 *
 * @throws Error when the numbers make no sense, so a wrong setting stops the job instead of
 *   running no tests and passing
 */
export function filesOfPart(partNumber: number, partCount: number): string[] {
  const isPossible =
    Number.isInteger(partNumber) &&
    Number.isInteger(partCount) &&
    partNumber >= 1 &&
    partNumber <= partCount;
  if (!isPossible) {
    throw new Error(`There is no part ${partNumber} of ${partCount}.`);
  }
  const part = splitIntoParts(browserTestFiles(), readMeasuredSeconds(), partCount)[partNumber - 1];
  if (part === undefined || part.files.length === 0) {
    throw new Error(`Part ${partNumber} of ${partCount} has no test files.`);
  }
  // By name, so a log reads in the same order as the folder.
  return [...part.files].sort();
}

// Only when the file is started as a command, not when the test imports it.
if (process.argv[1] !== undefined && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.stdout.write(
    `${filesOfPart(Number(process.argv[2]), Number(process.argv[3])).join('\n')}\n`,
  );
}
