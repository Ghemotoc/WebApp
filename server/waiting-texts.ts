/**
 * Texts that may wait for their translation (story S1-E19-04; Robert, 2 Jan 2027: "we do English
 * first").
 *
 * src/locales/waiting-for-translation.json lists the texts that are in English only for now, each as
 * "file:key", for example "writing:adult.note". Until a language has its own words, it gets the
 * English ones, put into its file while the site or the apps are built. So no screen is empty, no
 * screen shows a key, and the website downloads nothing extra.
 * Who uses it: vite.config.ts (waitingTextsPlugin: the website and its tests),
 * scripts/check-i18n-keys.ts (a listed text is not "missing") and scripts/contracts/app-texts.ts
 * (the apps). What it reads: the waiting list and the English locale files.
 * The first HTML of a page is built without Vite, but words it reads through pageTextsIn()
 * (server/page-texts.ts) fall back to English too, so they may wait. Not covered: email,
 * statements and linkCards, which the server reads as they are.
 * Legal, age, parent, report and safety texts may not wait either: the check refuses them
 * (scripts/texts-in-every-language.ts).
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import type { Plugin } from 'vite';

/** The list, inside src/locales. It is not in a language folder, so nothing reads it as a text. */
export const waitingListFile = 'waiting-for-translation.json';

/** A translation file: text values, possibly grouped in nested objects. */
export interface TextTree {
  [key: string]: string | TextTree;
}

/** The endings i18next gives the forms of a plural text. */
const pluralEnding = /_(zero|one|two|few|many|other)$/;

/**
 * The plural forms in one fixed order, from small to large. Two versions of Node name the forms of
 * a language in a different order, and the app texts made from them must be the same on every
 * computer, so the order comes from this list (PR 1193).
 */
const pluralFormsInOrder = ['zero', 'one', 'two', 'few', 'many', 'other'] as const;

/**
 * Reads the waiting list.
 *
 * @param localesFolder - absolute path of src/locales
 * @returns the entries, such as "writing:adult.note"; none when there is no list
 * Errors: throws when the file is not JSON or has no "keys" list.
 */
export function readWaitingKeys(localesFolder: string): string[] {
  const path = join(localesFolder, waitingListFile);
  if (!existsSync(path)) return [];
  const list = JSON.parse(readFileSync(path, 'utf8')) as { keys?: unknown };
  if (!Array.isArray(list.keys)) throw new Error(`${waitingListFile} needs a "keys" list.`);
  return list.keys.map(String);
}

/**
 * The text at a dotted key.
 *
 * @param tree - a translation file
 * @param key - for example "adult.note"
 * @returns the text, or undefined when there is no text at that key
 */
export function textAt(tree: TextTree, key: string): string | undefined {
  let node: string | TextTree | undefined = tree;
  for (const part of key.split('.')) {
    node = typeof node === 'object' ? node[part] : undefined;
  }
  return typeof node === 'string' ? node : undefined;
}

/**
 * Puts a text at a dotted key, making the groups on the way, unless one is there already.
 *
 * @param tree - the translation file to change
 * @param key - for example "adult.note"
 * @param text - the words
 */
function addText(tree: TextTree, key: string, text: string): void {
  const parts = key.split('.');
  const last = parts.pop() ?? key;
  let group = tree;
  for (const part of parts) {
    const next = group[part] ?? {};
    // A text where a group should be: leave the file as it is, the check reports the key.
    if (typeof next === 'string') return;
    group[part] = next;
    group = next;
  }
  group[last] ??= text;
}

/**
 * The keys a language needs for one waiting key: the key itself, or, for a plural, each form the
 * language uses.
 *
 * @param language - "ro"
 * @param key - an English key, for example "chapters_other"
 * @param english - the English file
 * @returns pairs of [the language's key, the English text it shows meanwhile]
 */
function textsFor(language: string, key: string, english: TextTree): [string, string][] {
  const text = textAt(english, key);
  if (text === undefined) return [];
  const base = key.replace(pluralEnding, '');
  // Not a plural: only English texts with an "_other" form are.
  const other = textAt(english, `${base}_other`);
  if (base === key || other === undefined) return [[key, text]];
  const one = textAt(english, `${base}_one`) ?? other;
  const formsOfLanguage = new Intl.PluralRules(language).resolvedOptions().pluralCategories;
  const forms = pluralFormsInOrder.filter((form) => formsOfLanguage.includes(form));
  return forms.map((form) => [`${base}_${form}`, form === 'one' ? one : other]);
}

/** What fillWaitingTexts() needs to know about one file. */
export interface FileToFill {
  /** The language of the file, for example "ro". */
  language: string;
  /** The file's name without .json, for example "writing". */
  namespace: string;
  /** The same file in English. */
  english: TextTree;
  /** The waiting list. */
  waitingKeys: string[];
}

/**
 * One language's file with the English words where a listed text isn't translated yet.
 *
 * @param tree - the language's file, left as it is
 * @param file - which file it is, its English twin and the waiting list
 * @returns a copy with the English texts added; a text the language has stays
 */
export function fillWaitingTexts(tree: TextTree, file: FileToFill): TextTree {
  const filled = structuredClone(tree);
  const prefix = `${file.namespace}:`;
  for (const entry of file.waitingKeys) {
    if (!entry.startsWith(prefix)) continue;
    const key = entry.slice(prefix.length);
    for (const [neededKey, text] of textsFor(file.language, key, file.english)) {
      addText(filled, neededKey, text);
    }
  }
  return filled;
}

/**
 * Reads one locale file as the site and the apps will have it.
 *
 * @param localesFolder - absolute path of src/locales
 * @param language - the language folder, such as "ro"
 * @param namespace - the file's name without .json
 * @returns the file, with English words for the texts that wait
 * Errors: throws when the file (or its English twin) is not there or is not JSON.
 */
export function readFilledLocale(
  localesFolder: string,
  language: string,
  namespace: string,
): TextTree {
  const read = (folder: string): TextTree =>
    JSON.parse(readFileSync(join(localesFolder, folder, `${namespace}.json`), 'utf8')) as TextTree;
  const own = read(language);
  if (language === 'en') return own;
  const waitingKeys = readWaitingKeys(localesFolder);
  if (!waitingKeys.some((entry) => entry.startsWith(`${namespace}:`))) return own;
  return fillWaitingTexts(own, { language, namespace, english: read('en'), waitingKeys });
}

/**
 * The Vite plugin that does the filling when the website (or a unit test) imports a locale file.
 *
 * @param localesFolder - absolute path of src/locales
 * @returns the plugin; it changes only the locale files that have a waiting text
 */
export function waitingTextsPlugin(localesFolder: string): Plugin {
  const localeFile = /\/src\/locales\/([a-z]+)\/([\w-]+)\.json$/;
  return {
    name: 'waiting-texts',
    // Before Vite turns the JSON into a module, so what we return is still JSON.
    enforce: 'pre',
    transform(_code, id) {
      const [, language, namespace] = localeFile.exec(id) ?? [];
      if (language === undefined || namespace === undefined || language === 'en') return null;
      // The dev server reads the file again when the list changes.
      this.addWatchFile(join(localesFolder, waitingListFile));
      const waiting = readWaitingKeys(localesFolder);
      if (!waiting.some((entry) => entry.startsWith(`${namespace}:`))) return null;
      return {
        code: JSON.stringify(readFilledLocale(localesFolder, language, namespace)),
        map: null,
      };
    },
  };
}
