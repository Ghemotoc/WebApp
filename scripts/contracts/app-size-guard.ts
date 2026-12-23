/**
 * The CI guard that keeps typed sizes out of the app screens (S1-E16-16; Robert, 23 Dec 2026:
 * "Everything should become a system").
 *
 * Rule: a screen takes every text size, gap, corner, icon and height by name from GhemotocText,
 * GhemotocSpace, GhemotocSize, GhemotocFixed or GhemotocRadii. The numbers live in one file,
 * contracts/app-sizes.json, so a new size there reaches every screen at once.
 *
 * Second rule (S1-E16-17b): a screen takes its buttons, fields and chips from the shared parts in
 * `components/`, never from Material itself, so one change there reaches every screen too.
 *
 * Who runs it: `npm run apps:size-guard` (CI, job "checks", and scripts/run-all-checks.sh).
 * What it reads: the Kotlin screens (shared/ui and the Android frame), comments left out, never
 * tests. What it reports: each file, line and text that breaks the rule; it exits with 1.
 */
import { readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { filesToCheck } from './app-staff-guard';

/** The folders with screens. */
export const screenFolders = [
  'apps/kotlin/shared/ui/src/commonMain/kotlin',
  'apps/kotlin/shared/ui/src/androidMain/kotlin',
  'apps/kotlin/shared/ui/src/iosMain/kotlin',
  'apps/kotlin/androidApp/src/main/kotlin',
];

/** The shared screens' folder, where the exceptions below live. */
const sharedScreens = 'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui';

/**
 * What may still hold a number. A path that ends in "/" is a folder. This list only gets shorter:
 * never add a screen to it, give the size a name in contracts/app-sizes.json instead.
 */
export const allowedPaths = [
  // The sizes, corners and type styles themselves.
  `${sharedScreens}/theme/`,
  // The writing screens change in S1-E16-13; they move to the names once that is in main.
  `${sharedScreens}/write/`,
];

/**
 * Where Material's own buttons, fields and chips may be used: the shared parts, and the Google and
 * Apple buttons, which keep the companies' own look (DoD, third-party buttons).
 */
export const materialPaths = [
  `${sharedScreens}/components/`,
  `${sharedScreens}/signin/CompanyButtons.kt`,
  // The writing screens move to the shared parts with S1-E16-13.
  `${sharedScreens}/write/`,
];

/** Material's controls that have a shared part. */
const materialControl =
  /import androidx\.compose\.material3\.(?:\w*Button|\w*TextField|\w*Chip|\*)(?!\w)/g;

/** What a screen may not type. */
const patterns: ReadonlyArray<{ pattern: RegExp; reason: string }> = [
  { pattern: /(?<![\w.])\d+(?:\.\d+)?f?\)?\.(?:dp|sp)\b/g, reason: 'a typed size' },
  { pattern: /\bDp\(\s*-?\d[\d.]*f?/g, reason: 'a typed size' },
  // A number hidden in a constant. The one exception is the website's own rule for cover titles.
  {
    pattern: /\b(?!MINIMUM_COVER_TITLE_SIZE\b)[A-Z][A-Z0-9_]+\.(?:dp|sp)\b/g,
    reason: 'a size in a constant',
  },
  { pattern: /\btypography\.\w+/g, reason: 'a Material text style instead of GhemotocText' },
  { pattern: /\bGhemotocTypeScale\.\w+/g, reason: 'a website text style instead of GhemotocText' },
];

/** One typed size in one file. */
export interface SizeFinding {
  /** The file, from the repository root. */
  file: string;
  /** The line, counted from 1. */
  line: number;
  /** What stands there. */
  text: string;
  /** Why it isn't allowed. */
  reason: string;
}

/**
 * Takes the comments out of Kotlin code but keeps every line break, so line numbers stay right.
 *
 * @param code the source text.
 * @returns the code without its comments; strings stay as they are.
 */
export function withoutCommentText(code: string): string {
  // Strings come first in the pattern, so "//" inside a string stays part of the string.
  const stringOrComment = /"(?:\\.|[^"\\\n])*"|\/\/[^\n]*|\/\*[\s\S]*?(?:\*\/|$)/g;
  return code.replace(stringOrComment, (match) =>
    match.startsWith('/') ? match.replace(/[^\n]/g, '') : match,
  );
}

/**
 * Checks one screen file.
 *
 * @param file the file's path from the repository root.
 * @param code its contents.
 * @returns the sizes it types itself.
 */
export function checkScreen(file: string, code: string): SizeFinding[] {
  return withoutCommentText(code)
    .split('\n')
    .flatMap((line, index) =>
      patterns.flatMap(({ pattern, reason }) =>
        (line.match(pattern) ?? []).map((text) => ({ file, line: index + 1, text, reason })),
      ),
    );
}

/**
 * Finds Material's own buttons, fields and chips in one screen file.
 *
 * @param file the file's path from the repository root.
 * @param code its contents.
 * @returns the controls that should be a shared part; none in the files that may use them.
 */
export function checkControls(file: string, code: string): SizeFinding[] {
  if (isAllowedPath(file, materialPaths)) return [];
  return withoutCommentText(code)
    .split('\n')
    .flatMap((line, index) =>
      (line.match(materialControl) ?? []).map((text) => ({
        file,
        line: index + 1,
        text,
        reason: 'a Material control instead of a shared part from components/',
      })),
    );
}

/** Says whether a file stands on a list of exceptions; a path that ends in "/" is a folder. */
export function isAllowedPath(file: string, paths: readonly string[] = allowedPaths): boolean {
  return paths.some((path) => (path.endsWith('/') ? file.startsWith(path) : file === path));
}

/**
 * Checks every screen.
 *
 * @param root the repository root.
 * @returns the typed sizes and Material controls outside the exceptions, and the exceptions no longer needed.
 */
export function checkScreens(root: string): { findings: SizeFinding[]; unused: string[] } {
  // Step 1: read every Kotlin file with screens.
  const screens = screenFolders
    .flatMap((folder) => filesToCheck(join(root, folder)))
    .filter((path) => path.endsWith('.kt'))
    .map((path) => ({ file: relative(root, path), code: readFileSync(path, 'utf8') }));
  const all = screens.flatMap(({ file, code }) => checkScreen(file, code));
  const controls = screens.flatMap(({ file, code }) => checkControls(file, code));
  // Step 2: an exception that covers nothing any more has to leave the list.
  const unused = allowedPaths.filter((path) => !all.some(({ file }) => file.startsWith(path)));
  return { findings: [...all.filter(({ file }) => !isAllowedPath(file)), ...controls], unused };
}

/** Runs from the command line and fails when a screen types a size. */
function main(): void {
  const { findings, unused } = checkScreens(process.cwd());
  if (findings.length === 0 && unused.length === 0) {
    console.log('Every app screen takes its sizes and its controls from the shared system.');
    return;
  }
  for (const { file, line, text, reason } of findings) {
    console.error(`${file}:${line}: ${text} (${reason})`);
  }
  for (const path of unused) {
    console.error(`${path} holds no typed size any more: take it off allowedPaths.`);
  }
  if (findings.length > 0) {
    console.error('Give each size a name in contracts/app-sizes.json, then npm run apps:theme.');
    console.error(
      'Use the shared buttons, fields and chips in ui/components (apps/kotlin/README.md).',
    );
  }
  process.exit(1);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
