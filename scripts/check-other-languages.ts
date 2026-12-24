/**
 * The part of `npm run i18n:check` for the languages after English and Romanian: Swedish,
 * Norwegian, Danish, German, French, Spanish, Italian and Portuguese (S1-E18-01; it began with the
 * three Nordic ones in bundle MARKETS-2, part a).
 *
 * What it checks, against the English file:
 * 1. Missing texts. A language may be half done while it is being translated: what is missing reads
 *    in English, so it is a warning. In a language listed in completeLanguages it is a failure.
 *    Staff texts are never missing: staff pages stay in English and Romanian.
 * 2. Texts that shouldn't be there: a key English doesn't have (a typo, or a key renamed in
 *    English) and a whole staff file. Always a failure.
 * 3. Plurals. Each language needs its own forms, not the English ones: Swedish has two, French,
 *    Spanish, Italian and Portuguese have a third for a million ("un million de mots").
 * 4. Placeholders such as {{productName}}. One that English doesn't have (a misspelt one) shows as
 *    "{{…}}" on the page, so it is a failure. One that is left out is a warning, because a language
 *    may not need it: English "{{article}}" (a or an) says nothing in Swedish.
 * Who calls it: scripts/check-i18n-keys.ts. What it calls: the shared list of staff texts.
 */
import { interfaceLanguages } from '../src/schemas/interfaceLanguages';

import { isReadByStaffOnly, staffFiles } from './contracts/staff-texts';

/** Each file's texts by key, for one language: { common: { "nav.home": "Home" } } as maps. */
export type LanguageFiles = Map<string, Map<string, string>>;

/** What the check found: failures, and warnings that don't fail the build. */
export interface LanguageFindings {
  problems: string[];
  warnings: string[];
}

/** The languages this file checks: every interface language after English and Romanian. */
export const otherLanguages: readonly string[] = interfaceLanguages.filter(
  (language) => language !== 'en' && language !== 'ro',
);

/**
 * The languages that must have every member text. Add a language in the pull request that brings its
 * last text, before staff open it: the check can't read which languages are open in the database.
 */
export const completeLanguages: readonly string[] = [
  'sv',
  'nb',
  'da',
  'de',
  'fr',
  'es',
  'it',
  'pt',
];

/** Files no other language needs: the staff pages', and /design, which only developers open. */
const filesInTwoLanguages: readonly string[] = [...staffFiles, 'design'];

/** The endings i18next puts on a plural text's key. */
const pluralEnding = /_(zero|one|two|few|many|other)$/;

/**
 * Splits a plural key into its text and its form.
 *
 * @param key - for example "chapters_other"
 * @param english - the English file; a key is a plural only when English has "<text>_other"
 * @returns the text's name ("chapters"), or null for an ordinary key
 */
function pluralTextOf(key: string, english: Map<string, string>): string | null {
  const text = key.replace(pluralEnding, '');
  return text !== key && english.has(`${text}_other`) ? text : null;
}

/**
 * The keys a language needs for one English file: the ordinary ones, and each plural in the forms
 * the language itself uses.
 *
 * @param language - "sv"
 * @param namespace - the file's name
 * @param english - the English file
 * @returns the keys, staff texts left out
 */
export function keysNeededIn(
  language: string,
  namespace: string,
  english: Map<string, string>,
): Set<string> {
  if (filesInTwoLanguages.includes(namespace)) return new Set();
  const forms = new Intl.PluralRules(language).resolvedOptions().pluralCategories;
  const needed = new Set<string>();
  for (const key of english.keys()) {
    // Step 1: staff texts stay in English and Romanian, also inside a file members read.
    if (isReadByStaffOnly([namespace, ...key.split('.')])) continue;
    // Step 2: a plural text needs this language's forms; any other text is needed as it is.
    const pluralText = pluralTextOf(key, english);
    if (pluralText === null) needed.add(key);
    else for (const form of forms) needed.add(`${pluralText}_${form}`);
  }
  return needed;
}

/**
 * The placeholders in a text.
 *
 * @param text - for example "{{count}} chapters by {{name}}"
 * @returns their names, each once ("count", "name")
 */
function placeholdersIn(text: string): Set<string> {
  return new Set([...text.matchAll(/\{\{\s*([\w.]+)[^}]*\}\}/g)].map((match) => match[1] ?? ''));
}

/**
 * Compares one text's placeholders with the English ones.
 *
 * @param place - "sv/common.json: "nav.home"", for the messages
 * @param text - the translated text
 * @param original - the English text
 * @returns a failure for each unknown placeholder, a warning for each one left out
 */
function comparePlaceholders(place: string, text: string, original: string): LanguageFindings {
  const [found, wanted] = [placeholdersIn(text), placeholdersIn(original)];
  return {
    problems: [...found]
      .filter((name) => !wanted.has(name))
      .map((name) => `${place} has {{${name}}}, which en doesn't`),
    warnings: [...wanted]
      // "one chapter" says the number in words.
      .filter((name) => name !== 'count' && !found.has(name))
      .map((name) => `${place} leaves out {{${name}}}`),
  };
}

/**
 * Checks the texts one language has in one file.
 *
 * @param file - "sv/common.json", for the messages
 * @param translated - the language's file
 * @param english - the English file, empty when English has no such file
 * @returns a failure per text or placeholder that shouldn't be there, a warning per one left out
 */
function checkTexts(
  file: string,
  translated: Map<string, string>,
  english: Map<string, string>,
): LanguageFindings {
  const findings: LanguageFindings = { problems: [], warnings: [] };
  for (const [key, text] of translated) {
    // The English text it translates. A plural form that English lacks compares with "_other".
    const original = english.get(key) ?? english.get(`${pluralTextOf(key, english)}_other`);
    if (original === undefined) {
      findings.problems.push(`${file} has "${key}", which en doesn't`);
      continue;
    }
    const placeholders = comparePlaceholders(`${file}: "${key}"`, text, original);
    findings.problems.push(...placeholders.problems);
    findings.warnings.push(...placeholders.warnings);
  }
  return findings;
}

/**
 * Compares one language with English (the four checks in the file header).
 *
 * @param language - "sv"
 * @param translatedFiles - the language's files; empty while it has none
 * @param englishFiles - the English files
 * @param isComplete - whether a missing text is a failure (completeLanguages)
 * @returns the failures and the warnings
 */
export function compareLanguage(
  language: string,
  translatedFiles: LanguageFiles,
  englishFiles: LanguageFiles,
  isComplete = completeLanguages.includes(language),
): LanguageFindings {
  const findings: LanguageFindings = { problems: [], warnings: [] };
  // Step 1: count the texts each file still misses.
  for (const [namespace, english] of englishFiles) {
    const needed = keysNeededIn(language, namespace, english);
    const translated = translatedFiles.get(namespace) ?? new Map<string, string>();
    const missing = [...needed].filter((key) => !translated.has(key));
    if (missing.length === 0) continue;
    const line = `${language}/${namespace}.json: ${missing.length} of ${needed.size} texts not translated yet (they read in English), first "${missing[0]}"`;
    (isComplete ? findings.problems : findings.warnings).push(line);
  }
  // Step 2: what is there must belong there.
  for (const [namespace, translated] of translatedFiles) {
    const file = `${language}/${namespace}.json`;
    if (filesInTwoLanguages.includes(namespace)) {
      findings.problems.push(`${file} is for staff or developers, who read English or Romanian`);
      continue;
    }
    const found = checkTexts(file, translated, englishFiles.get(namespace) ?? new Map());
    findings.problems.push(...found.problems);
    findings.warnings.push(...found.warnings);
  }
  return findings;
}
