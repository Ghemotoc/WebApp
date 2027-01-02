/**
 * The translation check behind `npm run i18n:check` (story S1-E1-01; S1-E1-04 builds on it).
 *
 * Who runs it: you, and CI on every pull request. It exits with code 1 when something is wrong.
 * What it reads: every JSON file in src/locales/.
 * What it checks:
 * 1. Every key exists in both languages (CLAUDE.md rule 4: add keys to both ro and en).
 * 2. Romanian text uses the comma-below letters ș and ț, never the cedilla look-alikes ş and ţ
 *    (CLAUDE.md rule 4). Added here because a wrong letter is easy to paste and hard to see. It uses
 *    the same rule as the app's text fields, src/lib/romanian-text.ts (S1-E1-04): a text is wrong
 *    when correcting its letters would change it.
 * 3. The other languages' folders (src/locales/sv/ and so on; S1-E18-01): the rules are in
 *    scripts/check-other-languages.ts. A language may be half done; only one that is listed as
 *    complete must have every text.
 * 4. English text uses American spelling (S1-E18-19): scripts/check-american-spelling.ts.
 * 5. A text on the waiting list (src/locales/waiting-for-translation.json; S1-E19-04) may be in
 *    English only. Once every language has it, the check says to take it off the list. Legal,
 *    age, parent, report and safety texts may not wait: scripts/texts-in-every-language.ts.
 */
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

import {
  fillWaitingTexts,
  readWaitingKeys,
  waitingListFile,
  type TextTree,
} from '../server/waiting-texts';
import { normaliseRomanianLetters } from '../src/lib/romanian-text';

import { findBritishSpellings } from './check-american-spelling';
import {
  compareLanguage,
  completeLanguages,
  otherLanguages,
  type LanguageFindings,
} from './check-other-languages';
import { reasonNotToWait } from './texts-in-every-language';

/** The languages that must have the same keys. */
export const localeLanguages = ['ro', 'en'] as const;

/** A translation file's contents: text values, possibly grouped in nested objects. */
export interface TranslationTree {
  [key: string]: string | TranslationTree;
}

/** One problem the check found, written so a non-developer can act on it. */
export type TranslationProblem = string;

/**
 * Turns nested translations into a flat map of dotted keys, for example { "home.welcome": "..." }.
 *
 * @param tree - the parsed JSON file
 * @param prefix - the key path so far (used when walking into nested groups)
 * @returns every text value by its full key
 */
export function flattenTranslations(tree: TranslationTree, prefix = ''): Map<string, string> {
  const flatTranslations = new Map<string, string>();

  for (const [key, value] of Object.entries(tree)) {
    const fullKey = prefix === '' ? key : `${prefix}.${key}`;
    if (typeof value === 'string') {
      flatTranslations.set(fullKey, value);
      continue;
    }
    // A nested group: add all of its keys under this key's path.
    for (const [nestedKey, nestedValue] of flattenTranslations(value, fullKey)) {
      flatTranslations.set(nestedKey, nestedValue);
    }
  }

  return flatTranslations;
}

/**
 * Lists keys that exist in one language's file but not the other's.
 *
 * @param namespace - the file name without .json, for example "common"
 * @param romanian - the flattened Romanian file
 * @param english - the flattened English file
 * @returns one problem per missing key
 */
export function findMissingKeys(
  namespace: string,
  romanian: Map<string, string>,
  english: Map<string, string>,
): TranslationProblem[] {
  const problems: TranslationProblem[] = [];

  // Keys in Romanian with no English text, then the other way round.
  for (const key of romanian.keys()) {
    if (!english.has(key)) problems.push(`${namespace}.json: "${key}" is missing in en`);
  }
  for (const key of english.keys()) {
    if (!romanian.has(key)) problems.push(`${namespace}.json: "${key}" is missing in ro`);
  }

  return problems;
}

/**
 * Lists Romanian texts that use a cedilla letter instead of ș or ț.
 *
 * @param namespace - the file name without .json
 * @param romanian - the flattened Romanian file
 * @returns one problem per text with a cedilla letter
 */
export function findCedillaLetters(
  namespace: string,
  romanian: Map<string, string>,
): TranslationProblem[] {
  return [...romanian.entries()]
    .filter(([, text]) => normaliseRomanianLetters(text) !== text)
    .map(([key]) => `${namespace}.json: "${key}" uses ş or ţ; use ș or ț (comma below)`);
}

/**
 * Reads one translation file as it is written.
 *
 * @param localesFolder - absolute path of src/locales
 * @param language - the folder's name, such as "en"
 * @param fileName - such as "common.json"
 * @returns its contents; empty when there is no such file
 */
function readTree(localesFolder: string, language: string, fileName: string): TextTree {
  const path = join(localesFolder, language, fileName);
  return existsSync(path) ? (JSON.parse(readFileSync(path, 'utf8')) as TextTree) : {};
}

/**
 * Whether every language has its own words for one listed text.
 *
 * @param localesFolder - absolute path of src/locales
 * @param namespace - the file's name without .json
 * @param key - the English key
 * @returns true when no language would still show English
 */
function isTranslatedEverywhere(localesFolder: string, namespace: string, key: string): boolean {
  return ['ro', ...otherLanguages].every((language) => {
    const tree = readTree(localesFolder, language, `${namespace}.json`);
    // Filling with only this text changes nothing when the language has it already.
    const filled = fillWaitingTexts(tree, {
      language,
      namespace,
      english: readTree(localesFolder, 'en', `${namespace}.json`),
      waitingKeys: [`${namespace}:${key}`],
    });
    return flattenTranslations(filled).size === flattenTranslations(tree).size;
  });
}

/**
 * Runs check 5 on the waiting list itself.
 *
 * @param localesFolder - absolute path of src/locales
 * @returns one problem per line that shouldn't be on the list
 */
export function checkWaitingList(localesFolder: string): TranslationProblem[] {
  const problems: TranslationProblem[] = [];
  for (const entry of readWaitingKeys(localesFolder)) {
    const [namespace = '', key = ''] = entry.split(':');
    const line = `${waitingListFile}: "${entry}"`;
    const whyNot = reasonNotToWait(entry);
    const english = flattenTranslations(readTree(localesFolder, 'en', `${namespace}.json`));
    if (!english.has(key)) {
      problems.push(`${line} is not an English text; write it as "file:key" or take it off`);
    } else if (whyNot !== undefined) {
      problems.push(`${line} ${whyNot}`);
    } else if (isTranslatedEverywhere(localesFolder, namespace, key)) {
      problems.push(`${line} has every language now; take it off the list`);
    }
  }
  return problems;
}

/**
 * Reads one language's translation files.
 *
 * @param localesFolder - absolute path of src/locales
 * @param language - the folder's name, such as "ro"
 * @returns each namespace with its flattened translations, as the site will have them: a text on
 *   the waiting list that the language lacks is there in English
 * Errors: throws if a file is not valid JSON, naming the file.
 */
function readLanguage(localesFolder: string, language: string): Map<string, Map<string, string>> {
  const namespaces = new Map<string, Map<string, string>>();
  const languageFolder = join(localesFolder, language);
  const waitingKeys = language === 'en' ? [] : readWaitingKeys(localesFolder);

  for (const fileName of readdirSync(languageFolder).filter((name) => name.endsWith('.json'))) {
    const filePath = join(languageFolder, fileName);
    try {
      const tree = JSON.parse(readFileSync(filePath, 'utf8')) as TranslationTree;
      const namespace = fileName.replace(/\.json$/, '');
      const filled = waitingKeys.some((entry) => entry.startsWith(`${namespace}:`))
        ? fillWaitingTexts(tree, {
            language,
            namespace,
            english: readTree(localesFolder, 'en', fileName),
            waitingKeys,
          })
        : tree;
      namespaces.set(namespace, flattenTranslations(filled));
    } catch (error) {
      throw new Error(`${language}/${fileName} is not valid JSON: ${String(error)}`);
    }
  }

  return namespaces;
}

/**
 * Runs every check on the locale folder.
 *
 * @param localesFolder - absolute path of src/locales
 * @returns every problem found; an empty list means the translations are complete
 */
export function checkLocales(localesFolder: string): TranslationProblem[] {
  const romanianFiles = readLanguage(localesFolder, 'ro');
  const englishFiles = readLanguage(localesFolder, 'en');
  const namespaceNames = new Set([...romanianFiles.keys(), ...englishFiles.keys()]);
  const problems: TranslationProblem[] = [];

  // For each file name in either language: it must exist in both, with the same keys.
  for (const namespace of namespaceNames) {
    const romanian = romanianFiles.get(namespace);
    const english = englishFiles.get(namespace);
    if (romanian === undefined || english === undefined) {
      problems.push(`${namespace}.json exists in only one of ro and en`);
      continue;
    }
    problems.push(...findMissingKeys(namespace, romanian, english));
    problems.push(...findCedillaLetters(namespace, romanian));
    problems.push(...findBritishSpellings(namespace, english));
  }

  return problems;
}

/**
 * Runs check 3 on every other language that has a folder.
 *
 * @param localesFolder - absolute path of src/locales
 * @returns the failures and warnings of those languages together
 */
export function checkOtherLanguages(localesFolder: string): LanguageFindings {
  const englishFiles = readLanguage(localesFolder, 'en');
  const findings: LanguageFindings = { problems: [], warnings: [] };
  for (const language of otherLanguages) {
    // A language with no folder hasn't started: nothing to say, unless it must be complete.
    const hasStarted = existsSync(join(localesFolder, language));
    if (!hasStarted && !completeLanguages.includes(language)) continue;
    const files = hasStarted ? readLanguage(localesFolder, language) : new Map();
    const found = compareLanguage(language, files, englishFiles);
    findings.problems.push(...found.problems);
    findings.warnings.push(...found.warnings);
  }
  return findings;
}

/** Runs the check from the command line and sets the exit code CI reads. */
function main(): void {
  const localesFolder = fileURLToPath(new URL('../src/locales', import.meta.url));
  const others = checkOtherLanguages(localesFolder);
  const problems = [
    ...checkLocales(localesFolder),
    ...others.problems,
    ...checkWaitingList(localesFolder),
  ];
  const waiting = readWaitingKeys(localesFolder).length;
  if (waiting > 0) console.log(`${waiting} text(s) wait for translation (${waitingListFile}).`);

  // Warnings first: they never fail the build, but a translator wants to see them.
  for (const warning of others.warnings) console.warn(`warning: ${warning}`);
  if (problems.length === 0) {
    console.log(
      'i18n check passed: ro and en have the same keys, Romanian uses ș and ț and English uses American spelling.',
    );
    return;
  }
  console.error(`i18n check failed with ${problems.length} problem(s):`);
  for (const problem of problems) console.error(`- ${problem}`);
  process.exitCode = 1;
}

// Run main() only when this file is started directly, not when a test imports it.
if (process.argv[1] !== undefined && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
