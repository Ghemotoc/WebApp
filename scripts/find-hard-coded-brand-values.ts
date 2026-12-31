/**
 * Finds the product name, site domain, email addresses or social handle typed anywhere they
 * shouldn't be (story S1-E1-01; decided 17 Oct 2026, 12:47: names are settings, not code).
 *
 * Who calls it: scripts/find-hard-coded-brand-values.test.ts, which runs in `npm test` and so in CI.
 * What it reads: every file under src/, supabase/, public/, e2e/, server/ and functions/, plus index.html.
 * Allowed places: src/config/brand.ts (the one brand config) and src/locales/ (the translations), plus
 * supabase/templates/, the auth emails generated from those two (S1-E2-01).
 * The search ignores letter case (Robert, 17 Oct 2026), so "GHEMOTOC", "ghemotoc.com" and
 * "ghemotoc.themagiccoffin.com" are all caught.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';

import { brand, brandDefaults } from '../src/config/brand';

/** Folders and files that must not contain a brand value. Paths are relative to the repository. */
export const scannedPaths = [
  'src',
  'supabase',
  'public',
  'e2e',
  'server',
  'functions',
  'index.html',
];

/** The only places a brand value may appear. A path ending in "/" allows the whole folder. */
export const allowedPaths = [
  'src/config/brand.ts',
  // The official social profiles' addresses (SEO-SAMEAS-1): brand config kept in files of its
  // own, the footer's four apart so the footer downloads only those (SOCIAL-FOOT-1).
  'src/config/socialProfiles.ts',
  'src/config/footerSocialProfiles.ts',
  'src/locales/',
  // Generated from the two places above by scripts/build-auth-email-templates.ts (S1-E2-01).
  'supabase/templates/',
  // The settings row with the brand names usernames may not imitate (S1-E2-04, decided 17 Oct
  // 2026, 19:43, Q5): the back end reads brand values from settings, and this is where they start.
  'supabase/migrations/20261017230005_s1_e2_04_brand_words.sql',
  // The file Pinterest made to check who owns the site, kept exactly as it came; it holds the
  // profile's name.
  'public/pinterest-d2b95.html',
  // The ending of every staff username (S1-E2-07c; Robert, 1 Dec 2026), read from settings.
  'supabase/migrations/20270205100919_s1_e2_07c_staff_handle_suffix.sql',
];

/** Folders inside the scanned paths that hold tool output, not our code. */
const ignoredFolderNames = new Set(['node_modules', '.temp', '.branches']);

/** One place a brand value was found. */
export interface BrandValueFinding {
  /** File path relative to the repository, with "/" separators. */
  filePath: string;
  /** Line number, starting at 1. */
  lineNumber: number;
  /** The brand value that was found, as written in the brand config. */
  value: string;
}

/**
 * The values to look for: today's defaults and whatever the current environment overrides them with.
 * Both are checked, so a rename can't hide the old name left behind in code.
 *
 * @returns unique values in lower case
 */
export function forbiddenBrandValues(): string[] {
  const candidates = [
    brandDefaults.productName,
    brandDefaults.siteDomain,
    brandDefaults.contactEmail,
    brandDefaults.supportEmail,
    brandDefaults.privacyEmail,
    brandDefaults.authoritiesEmail,
    brandDefaults.socialHandle,
    brandDefaults.companyName,
    brand.productName,
    brand.siteDomain,
    brand.contactEmail,
    brand.supportEmail,
    brand.privacyEmail,
    brand.authoritiesEmail,
    brand.socialHandle,
    brand.companyName,
  ];
  return [...new Set(candidates.map((value) => value.toLowerCase()))];
}

/**
 * Looks for brand values in one piece of text.
 *
 * @param text - the file's contents
 * @param filePath - used only to label the findings
 * @param values - the lower-case values to look for, from forbiddenBrandValues()
 * @returns one finding per line and value
 */
export function findBrandValuesInText(
  text: string,
  filePath: string,
  values: string[],
): BrandValueFinding[] {
  const findings: BrandValueFinding[] = [];
  const lines = text.split('\n');

  // Check each line against each value, ignoring letter case.
  lines.forEach((line, index) => {
    const lowerCaseLine = line.toLowerCase();
    for (const value of values) {
      if (lowerCaseLine.includes(value)) {
        findings.push({ filePath, lineNumber: index + 1, value });
      }
    }
  });

  return findings;
}

/**
 * Says whether a file is one of the allowed places for brand values.
 *
 * @param filePath - relative path with "/" separators
 * @returns true for src/config/brand.ts and anything under src/locales/
 */
export function isAllowedPath(filePath: string): boolean {
  return allowedPaths.some((allowedPath) =>
    allowedPath.endsWith('/') ? filePath.startsWith(allowedPath) : filePath === allowedPath,
  );
}

/**
 * Lists every file under a path, skipping tool output folders.
 *
 * @param absolutePath - a file or folder on disk
 * @returns absolute file paths; an empty list when the path doesn't exist yet
 */
function listFiles(absolutePath: string): string[] {
  // A scanned folder may not exist yet (for example e2e/ in a fresh clone); that's not an error.
  let stats;
  try {
    stats = statSync(absolutePath);
  } catch {
    return [];
  }
  if (stats.isFile()) {
    return [absolutePath];
  }

  // A folder: walk into each entry except the ignored ones.
  return readdirSync(absolutePath)
    .filter((entryName) => !ignoredFolderNames.has(entryName))
    .flatMap((entryName) => listFiles(join(absolutePath, entryName)));
}

/**
 * Scans the repository for brand values outside the allowed places.
 *
 * @param repositoryRoot - absolute path of the repository
 * @returns every finding; an empty list means the rule holds
 */
export function findHardCodedBrandValues(repositoryRoot: string): BrandValueFinding[] {
  const values = forbiddenBrandValues();

  // Collect every file in the scanned paths, as repository-relative paths with "/" separators.
  const filePaths = scannedPaths
    .flatMap((scannedPath) => listFiles(join(repositoryRoot, scannedPath)))
    .map((absolutePath) => relative(repositoryRoot, absolutePath).split(sep).join('/'));

  // Search each file that isn't an allowed place.
  return filePaths
    .filter((filePath) => !isAllowedPath(filePath))
    .flatMap((filePath) =>
      findBrandValuesInText(readFileSync(join(repositoryRoot, filePath), 'utf8'), filePath, values),
    );
}
