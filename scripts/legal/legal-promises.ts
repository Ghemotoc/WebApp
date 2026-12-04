/**
 * The promise register check (bundle FAQ-LEGAL-1; Robert, 4 Dec 2026: the FAQ, the About us page
 * and the home page never promise more than the published legal pages).
 *
 * What it is for: content/legal/promises.json lists every promise the website makes, the legal
 * section behind it and the website rows that repeat it. Its `legalFingerprint` is a hash of every
 * other file in content/legal/ (the drafts in both languages and after-the-invited-test.json).
 * When a legal file changes, the hash no longer matches and the test fails, so nobody changes a
 * legal page without looking at the FAQ rows that repeat it.
 * Who calls it: scripts/legal/legal-promises.test.ts (Vitest, in CI on every pull request), and
 * `npm run promises:stamp`, which writes the new fingerprint once the promises are checked.
 * What it calls: only the file system and node:crypto.
 */
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

/** The folder with the legal drafts. */
export const legalFolder = fileURLToPath(new URL('../../content/legal', import.meta.url));

/** The register's own file, left out of the fingerprint it holds. */
export const promisesFileName = 'promises.json';

/** The feature switches a promise can depend on (the hidden groups and the payments switch). */
export const knownSwitches = ['age_check', 'parental_consent', 'ad_network', 'payments'] as const;

/** The legal documents a promise can point to. */
export const knownDocuments = ['terms', 'privacy', 'guidelines'] as const;

/** The website rows a promise can be repeated in: a CMS kind, or a landing page by slug. */
export const knownPageKinds = ['question', 'home_page', 'help_page', 'landing_page'] as const;

/** One promise in the register. */
export interface LegalPromise {
  id: string;
  promise: string;
  legal: { document: string; section: string }[];
  switch: string | null;
  decision: string;
  pages: { kind: string; key: string }[];
}

/** The register as stored in content/legal/promises.json. */
export interface PromiseRegister {
  _about: string;
  legalFingerprint: string;
  promises: LegalPromise[];
}

/**
 * Lists every file under a folder, with paths relative to it, in a fixed order.
 * @param folder - the folder to walk
 * @returns the relative paths, sorted, with "/" between folders on every system
 */
function listFiles(folder: string): string[] {
  const entries = readdirSync(folder, { recursive: true, withFileTypes: true });
  const paths = entries
    .filter((entry) => entry.isFile())
    .map((entry) => relative(folder, join(entry.parentPath, entry.name)).split(sep).join('/'));
  return paths.sort();
}

/**
 * Works out the fingerprint of the legal files: one hash over each file's path and words.
 * @param folder - the legal folder (content/legal by default)
 * @returns a sha256 hex string; it changes when any legal file is added, removed or edited
 */
export function legalFingerprint(folder: string = legalFolder): string {
  const hash = createHash('sha256');
  // Step 1: every file but the register itself, in a fixed order.
  const files = listFiles(folder).filter((path) => path !== promisesFileName);
  // Step 2: the path and the words of each, so a renamed file changes the hash too.
  for (const path of files) {
    hash.update(`${path}\n`);
    hash.update(readFileSync(join(folder, path)));
    hash.update('\n');
  }
  return hash.digest('hex');
}

/**
 * Reads the register.
 * @param folder - the legal folder (content/legal by default)
 * @returns the parsed register
 * @throws SyntaxError when the file is not valid JSON
 */
export function readPromiseRegister(folder: string = legalFolder): PromiseRegister {
  return JSON.parse(readFileSync(join(folder, promisesFileName), 'utf8')) as PromiseRegister;
}

/**
 * Checks a promise's own words: the promise and the decision behind it.
 * @param name - the promise's id, for the messages
 * @param promise - one row of the register
 * @returns the problems, empty when both are there
 */
function wordProblems(name: string, promise: LegalPromise): string[] {
  const problems: string[] = [];
  if (!promise.promise?.trim()) problems.push(`${name}: says no promise`);
  if (!promise.decision?.trim()) problems.push(`${name}: names no decision`);
  return problems;
}

/**
 * Checks where a promise points: its legal sections and its switch.
 * @param name - the promise's id, for the messages
 * @param promise - one row of the register
 * @returns the problems, empty when every pointer is known
 */
function legalProblems(name: string, promise: LegalPromise): string[] {
  const legal = Array.isArray(promise.legal) ? promise.legal : [];
  const problems = legal.length === 0 ? [`${name}: points to no legal section`] : [];
  const documents: readonly string[] = knownDocuments;
  for (const section of legal) {
    if (!documents.includes(section.document)) {
      problems.push(`${name}: unknown legal document "${section.document}"`);
    }
  }
  const switches: readonly string[] = knownSwitches;
  if (promise.switch !== null && !switches.includes(promise.switch)) {
    problems.push(`${name}: unknown switch "${promise.switch}"`);
  }
  return problems;
}

/**
 * Checks the website rows that repeat a promise.
 * @param name - the promise's id, for the messages
 * @param promise - one row of the register
 * @returns the problems, empty when at least one known row is listed
 */
function pageProblems(name: string, promise: LegalPromise): string[] {
  const pages = Array.isArray(promise.pages) ? promise.pages : [];
  const problems = pages.length === 0 ? [`${name}: lists no website row that repeats it`] : [];
  const kinds: readonly string[] = knownPageKinds;
  for (const page of pages) {
    if (!kinds.includes(page.kind))
      problems.push(`${name}: unknown website row kind "${page.kind}"`);
  }
  return problems;
}

/**
 * Checks one promise's fields and returns what is wrong with it, in plain words.
 * @param promise - one row of the register
 * @returns the problems, empty when the row is complete
 */
function problemsWithPromise(promise: LegalPromise): string[] {
  const name = promise.id || '(a promise with no id)';
  return [
    ...wordProblems(name, promise),
    ...legalProblems(name, promise),
    ...pageProblems(name, promise),
  ];
}

/**
 * Checks the whole register: every row complete and every id used once.
 * @param register - the parsed register
 * @returns the problems, empty when the register is in order
 */
export function registerProblems(register: PromiseRegister): string[] {
  const problems = register.promises.flatMap(problemsWithPromise);
  const seen = new Set<string>();
  for (const promise of register.promises) {
    if (seen.has(promise.id)) problems.push(`${promise.id}: used twice`);
    seen.add(promise.id);
  }
  return problems;
}

/**
 * Writes the current fingerprint into the register, after someone checked every promise.
 * @param folder - the legal folder (content/legal by default)
 * @returns the fingerprint written
 */
export function stampPromiseRegister(folder: string = legalFolder): string {
  const fingerprint = legalFingerprint(folder);
  const registerPath = join(folder, promisesFileName);
  // Only the fingerprint's value changes, so the file keeps its formatting (Prettier checks it).
  const stamped = readFileSync(registerPath, 'utf8').replace(
    /"legalFingerprint": "[0-9a-f]*"/,
    `"legalFingerprint": "${fingerprint}"`,
  );
  writeFileSync(registerPath, stamped);
  return fingerprint;
}

// Run as a script (`npm run promises:stamp`): stamp the register and say so.
if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const fingerprint = stampPromiseRegister();
  console.log(`content/legal/promises.json stamped with ${fingerprint.slice(0, 12)}.`);
}
