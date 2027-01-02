/**
 * Turns the website's locale files into the apps' text files (APPS-2b, ADR 0017).
 *
 * Who runs it: `npm run apps:texts` writes the files; `npm run apps:texts:check` (CI, job
 * "checks") fails when the committed files no longer match the locale files, so the apps never
 * drift from the website's words (CLAUDE.md, section Apps: one source of truth).
 * What it reads: src/locales/<language>/<file>.json, for the languages in appLanguages.
 * What it writes: one Compose Multiplatform strings file per locale file, in
 * apps/kotlin/shared/ui/src/commonMain/composeResources/values[-<language>]/text_<file>.xml,
 * and the iPhone shell's string catalog (iosApp/iosApp/Localizable.xcstrings) for the few texts
 * SwiftUI draws itself, such as the tab bar. Android gets one small file per language with our own
 * words for the few texts its screen library brings along (S1-E16-39).
 * English is the default folder (`values/`), because an app opens in the phone's language when we
 * have it and in English otherwise, like the website (LANG-3; S1-E18-15). The list of languages and
 * the files that name them come from app-languages.ts.
 *
 * Staff never reach an app (Robert, 1 Dec 2026): staff files are left out by name, any subtree
 * named `staff` or `admin…` is dropped, and a locale file must be listed below as app text or as
 * website only, so a new file can't slip into the apps unseen.
 */
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { readFilledLocale } from '../../server/waiting-texts';

import { appLanguages, buildLanguageFiles, defaultLanguage } from './app-languages';
import { isStaffPath, staffFiles } from './staff-texts';

/** Where the website's locale files live. */
export const localesFolder = 'src/locales';

/** Where the generated app text files go. */
export const composeResourcesFolder = 'apps/kotlin/shared/ui/src/commonMain/composeResources';

/** The file that says which number each placeholder of a text has in the app (S1-E16-115). */
export const placeholderFile = `${composeResourcesFolder}/files/text-placeholders.txt`;

/** The Kotlin file with the version of that list. */
export const placeholderVersionFile =
  'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui/teamtexts/PlaceholderVersion.kt';

/** The language whose word order numbers the placeholders of a text in every language. */
const numberingLanguage = 'en';

/**
 * Website-only locale files: emails, search-engine text, the website's design-system page,
 * landing pages, the Canva flow (a website-only sheet in the native design, W06) and the page behind a
 * banned person's data copy link, which opens from an email, signed out (S1-E13-10).
 */
export const websiteOnlyFiles: readonly string[] = [
  'accountCopy',
  'canva',
  // A card that loads or didn't load, on the website; the apps use appStates (S1-E20-08a).
  'cards',
  // The relationship map's own words on the website; the apps draw their map another way (S1-E17-39).
  'castMap',
  'design',
  'email',
  // First readers, on the website first (S1-E3-24); they move to appFiles when the apps get it.
  'firstReaders',
  'firstReading',
  // The names of the icons of forums and spaces, on the website's forms only (S1-E20-28).
  'forumIcons',
  'footerPages',
  // A writer's paragraphs in Guess the title, on the website's settings only (S1-E11-114).
  'guessGame',
  // The contents bar of a writing guide, on the website's guide page only (S1-E11-123).
  'guidePage',
  // The yellow note on the website's Help page; the apps don't draw it (S1-E20-04).
  'helpPage',
  'landingPages',
  'llms',
  // The manuscript import; the apps have none (S1-E3-31).
  'manuscriptImport',
  'pageHeads',
  'pageNumbers',
  // The box with this week's prompt on the website's /prompts; the apps draw theirs another way (S1-E11-121).
  'promptBox',
  // The ways to the prompts and the Writers' hub in the website's menus and pages (S1-E21-01).
  'promptLinks',
  'searchPages',
  'seo',
  // The story page's own words on the website; the apps use appStory (S1-E20-13).
  'storyPage',
  // The credit of an open-license translation, on the website's story page only (S1-E5-40).
  'translationCredit',
];

/**
 * Member locale files that become app texts. A locale file must be in exactly one of the three
 * lists, so a new file (perhaps a staff one) can't reach the apps without someone choosing.
 */
export const appFiles: readonly string[] = [
  'account',
  'accountDeletion',
  'ads',
  'adultGate',
  'ageProof',
  'appAtlas',
  'appClasses',
  'appDownload',
  'appEmptyPages',
  'appForums',
  'appGuides',
  'appHelp',
  'appHome',
  'appInbox',
  'appLibrary',
  'appLinks',
  'appOwnStory',
  'appProfile',
  'appReader',
  'appReporting',
  'appSearch',
  'appSettings',
  'appSignIn',
  'appStates',
  'appStats',
  'appStory',
  'appWrite',
  'appearance',
  'atlas',
  'auth',
  'authorNames',
  'authorPages',
  'avatars',
  'certificates',
  'chapterEndAbout',
  'classCompetitions',
  'classPoints',
  'classicDownload',
  'comments',
  'common',
  'contact',
  'contests',
  'dataExport',
  'dataRequests',
  'discovery',
  'editions',
  'editor',
  'forums',
  'guides',
  'historicalDocument',
  'hub',
  'inbox',
  'joinPrompt',
  'legal',
  'library',
  'linkCards',
  'loginMethods',
  'mail',
  'manageChapters',
  'matureGate',
  'messages',
  'names',
  'notices',
  'notifications',
  'parentConsent',
  'people',
  'premium',
  'privacy',
  'prompts',
  'reading',
  'readingSettings',
  'recipes',
  'reporting',
  'safety',
  'search',
  'settingsReading',
  'sharedLink',
  'sharing',
  'sketch',
  'spaces',
  'statements',
  'storyArchive',
  'storyLanguages',
  'storyStats',
  'support',
  'teacherBadge',
  'teamMessage',
  'tips',
  'trial',
  'wordMeaning',
  'writing',
  'writingTimer',
  'yourWriting',
];

/**
 * The texts the iPhone's SwiftUI shell draws itself (tab bar labels), written to a string catalog
 * so iOS offers the app's own language picker (design board X38b). Every other text stays in the
 * Compose resources. Keys are `<file>:<key path>`, as i18next names them.
 */
export const iosShellKeys: readonly string[] = [
  'common:nav.home',
  'common:nav.library',
  'common:nav.write',
  'account:settings.groups.profile',
  'common:nav.search',
  'common:nav.together',
  'common:nav.inbox',
  // A visitor's fourth tab, the head over the shelves in the iPad's menu (S1-E16-54, 57).
  'common:nav.logIn',
  'library:tabs.shelves',
];

/**
 * The sentences iOS itself shows when it asks the reader for something, by their Info.plist key
 * (S1-E16-39). Info.plist holds the English one too, because iOS stops an app without it.
 */
export const iosPermissionKeys: Readonly<Record<string, string>> = {
  NSPhotoLibraryAddUsageDescription: 'appReader:quote.photos',
};

/**
 * Texts every app can show in each language, whatever its own language is (S1-E16-25): a
 * certificate prints in Romanian or English, as the member picks. Each is a file name and key
 * path; both languages go into both text files, as `eachLanguage__<language>__<file>__<key>`.
 */
export const eachLanguageKeyPaths: readonly string[] = [
  'appProfile.longDate',
  'appSignIn.months',
  'certificates.page.checkAt',
  'certificates.sheet',
];

/** The generated file that holds them, and the first part of their names. */
const eachLanguageFile = 'eachLanguage';

/** Where the iPhone shell's string catalog goes. */
export const iosStringCatalog = 'apps/kotlin/iosApp/iosApp/Localizable.xcstrings';

/** Where the sentences iOS shows for {@link iosPermissionKeys} go; Apple fixes the file's name. */
export const iosPermissionCatalog = 'apps/kotlin/iosApp/iosApp/InfoPlist.xcstrings';

/**
 * Texts of Android's own screen library that are wrong in some languages, and the text of ours that
 * takes their place (S1-E16-39). A screen reader says `close_sheet` on the dimmed page behind a
 * window; the library's German, Swedish and Portuguese words for it are "close the spreadsheet".
 */
export const androidLibraryKeys: Readonly<Record<string, string>> = {
  close_sheet: 'appLibrary:close',
};

/** Where Android's files for {@link androidLibraryKeys} go, one folder per language. */
export const androidResourcesFolder = 'apps/kotlin/androidApp/src/main/res';

/**
 * Folders that need a file of their own although the app has no such language: the library has words
 * for Portugal, and on a phone from Portugal those would win over ours for Portuguese.
 */
const androidRegionFolders: Readonly<Record<string, readonly string[]>> = { pt: ['pt-rPT'] };

/** A translation file: text, lists of text, or nested groups of them. */
export type TranslationNode = string | string[] | { [key: string]: TranslationNode };

/** One text the apps can show, flattened from a locale file. */
export type AppText =
  | { kind: 'string'; name: string; text: string }
  | { kind: 'plurals'; name: string; forms: Record<string, string> }
  | { kind: 'array'; name: string; items: string[] };

/** The plural endings i18next uses, which become Compose plural quantities. */
const pluralEndings = ['zero', 'one', 'two', 'few', 'many', 'other'] as const;

/**
 * Makes a resource name from a file name and a key path, such as common__home__welcome.
 * Two underscores join the parts so `a.b_c` and `a_b.c` can't collide.
 *
 * @param parts the file name, then each key on the way down.
 * @returns a name Kotlin accepts as an identifier.
 */
export function resourceName(parts: string[]): string {
  return parts.map((part) => part.replace(/[^A-Za-z0-9]/g, '_')).join('__');
}

/**
 * Finds the base keys in one group that are i18next plurals: every key that has `<base>_other`.
 *
 * @param keys the keys of one group in a locale file.
 * @returns the plural base names.
 */
export function pluralBases(keys: string[]): Set<string> {
  const bases = new Set<string>();
  for (const key of keys) {
    if (key.endsWith('_other')) bases.add(key.slice(0, -'_other'.length));
  }
  return bases;
}

/**
 * Splits a key into its plural base and quantity, when it is one of the group's plurals.
 *
 * @returns the base and the quantity, or undefined for an ordinary key.
 */
function pluralPart(
  key: string,
  bases: Set<string>,
): { base: string; quantity: string } | undefined {
  for (const ending of pluralEndings) {
    const base = key.slice(0, -(ending.length + 1));
    if (key.endsWith(`_${ending}`) && bases.has(base)) return { base, quantity: ending };
  }
  return undefined;
}

/**
 * Flattens one group of a locale file into app texts, walking down nested groups.
 *
 * @param node the group to flatten.
 * @param path the file name and keys leading to this group.
 * @param output where the texts are collected.
 */
export function flattenGroup(
  node: { [key: string]: TranslationNode },
  path: string[],
  output: AppText[],
): void {
  // Step 1: find which keys in this group are plural forms of one text.
  const bases = pluralBases(Object.keys(node));
  const pluralTexts = new Map<string, Record<string, string>>();

  for (const [key, value] of Object.entries(node)) {
    // Step 2: staff texts never reach an app.
    if (isStaffPath([...path, key])) continue;

    // Step 3: lists, plural forms, plain texts and nested groups each go their own way.
    const plural = typeof value === 'string' ? pluralPart(key, bases) : undefined;
    if (Array.isArray(value)) {
      output.push({ kind: 'array', name: resourceName([...path, key]), items: value });
    } else if (plural) {
      const forms = pluralTexts.get(plural.base) ?? {};
      forms[plural.quantity] = value as string;
      pluralTexts.set(plural.base, forms);
      // i18next uses `_zero` whenever the count is 0, but Compose follows the language's plural
      // rules, which have no zero form in Romanian or English. So the zero text is also its own
      // string (`<name>_zero`) for screens to show when the count is 0.
      if (plural.quantity === 'zero') {
        output.push({ kind: 'string', name: resourceName([...path, key]), text: value as string });
      }
    } else if (typeof value === 'string') {
      output.push({ kind: 'string', name: resourceName([...path, key]), text: value });
    } else {
      flattenGroup(value, [...path, key], output);
    }
  }

  // Step 4: each plural becomes one entry with all its forms.
  for (const [base, forms] of pluralTexts) {
    output.push({ kind: 'plurals', name: resourceName([...path, base]), forms });
  }
}

/**
 * Turns i18next placeholders ({{count}}) into the positional ones Compose fills (%1$s), and
 * returns the placeholder names in order so the XML can say which number is which.
 *
 * @param text one translated text.
 * @param order the placeholder names already numbered for this text (shared by plural forms).
 * @returns the text with positional placeholders.
 */
export function positionalPlaceholders(text: string, order: string[]): string {
  return text.replace(/\{\{\s*([A-Za-z0-9_]+)[^}]*\}\}/g, (_match, name: string) => {
    if (!order.includes(name)) order.push(name);
    return `%${order.indexOf(name) + 1}$s`;
  });
}

/**
 * Escapes a text for a Compose Multiplatform strings file: the backslash first (the reader turns
 * `\\n`, `\\t` and `\\uXXXX` into characters and `\\\\` into one backslash), then the XML
 * characters and the new line. Apostrophes and quotes stay as they are: unlike Android, Compose
 * reads them literally.
 *
 * @param text one text with positional placeholders already in place.
 * @returns the escaped text.
 */
export function escapeResourceText(text: string): string {
  return text
    .replace(/\\/g, '\\\\')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/\n/g, '\\n');
}

/**
 * Writes one app text as XML lines, with a comment naming its placeholders when it has any.
 *
 * @param entry the text to write.
 * @param numberedNames the placeholder names in their English order (placeholderOrder); a name
 *   the English text doesn't have comes after them.
 * @returns the XML lines for it.
 */
export function entryXml(entry: AppText, numberedNames: string[] = []): string[] {
  const order = [...numberedNames];
  const format = (text: string) => escapeResourceText(positionalPlaceholders(text, order));
  let lines: string[];
  if (entry.kind === 'string') {
    lines = [`    <string name="${entry.name}">${format(entry.text)}</string>`];
  } else if (entry.kind === 'array') {
    const items = entry.items.map((item) => `        <item>${format(item)}</item>`);
    lines = [`    <string-array name="${entry.name}">`, ...items, '    </string-array>'];
  } else {
    const forms = Object.entries(entry.forms).map(
      ([quantity, text]) => `        <item quantity="${quantity}">${format(text)}</item>`,
    );
    lines = [`    <plurals name="${entry.name}">`, ...forms, '    </plurals>'];
  }
  const note =
    order.length > 0
      ? [`    <!-- ${order.map((name, index) => `%${index + 1} = ${name}`).join(', ')} -->`]
      : [];
  return [...note, ...lines];
}

/** The sentences of one app text: one for a plain text, several for a list or a plural. */
function textsOf(entry: AppText): string[] {
  if (entry.kind === 'string') return [entry.text];
  if (entry.kind === 'array') return entry.items;
  return Object.values(entry.forms);
}

/**
 * Lists the placeholder names of a text in the order they first appear.
 *
 * Every language uses the English order (S1-E16-28): a screen fills placeholder 1 with the same
 * value in every language, and "{{from}} killed {{to}}" names the two the other way round in
 * Romanian. Numbered by its own order, that sentence would name the wrong killer.
 *
 * @param entry one English app text.
 * @returns the names, the first one first.
 */
export function placeholderOrder(entry: AppText): string[] {
  const order: string[] = [];
  textsOf(entry).forEach((text) => positionalPlaceholders(text, order));
  return order;
}

/**
 * Builds one whole strings file.
 *
 * @param sourceFile the locale file it comes from, named in the header.
 * @param entries the app texts in it.
 * @param orders each text's placeholder names in English order, by resource name.
 * @returns the file's contents.
 */
export function stringsFile(
  sourceFile: string,
  entries: AppText[],
  orders: Map<string, string[]> = new Map(),
): string {
  const header = [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/contracts/app-texts.ts from ${sourceFile} (APPS-2b). Don't edit: change the locale file and run npm run apps:texts. -->`,
    '<resources>',
  ];
  const lines = entries.flatMap((entry) => entryXml(entry, orders.get(entry.name)));
  return [...header, ...lines, '</resources>', ''].join('\n');
}

/**
 * Lists the locale files the apps use, failing when a file is in no list at all.
 *
 * @param fileNames the locale file names without .json.
 * @returns the file names that become app texts.
 * @throws Error naming each file that must first be listed as app text, staff or website only.
 */
export function appTextFiles(fileNames: string[]): string[] {
  const unlisted = fileNames.filter(
    (name) =>
      !appFiles.includes(name) && !staffFiles.includes(name) && !websiteOnlyFiles.includes(name),
  );
  if (unlisted.length > 0) {
    throw new Error(
      `List these locale files in scripts/contracts/app-texts.ts as app text, staff or website only: ${unlisted.join(', ')}.`,
    );
  }
  return fileNames.filter((name) => appFiles.includes(name));
}

/**
 * Reads one locale file and flattens it into app texts, checking no name is used twice.
 *
 * @param root the repository root.
 * @param source the locale file, relative to the root.
 * @param fileName its name without .json, the first part of every resource name.
 * @param seenNames the names already used in this language; the new ones are added.
 * @returns the app texts in the file.
 * @throws Error when two texts get the same resource name.
 */
function textsOfFile(
  root: string,
  source: string,
  fileName: string,
  seenNames: Set<string>,
): AppText[] {
  // A text that waits for its translation comes back in English (S1-E19-04).
  const [language = ''] = source.split('/').slice(-2);
  const tree = readFilledLocale(join(root, localesFolder), language, fileName);
  const entries: AppText[] = [];
  flattenGroup(tree, [fileName], entries);
  for (const entry of entries) {
    if (seenNames.has(entry.name))
      throw new Error(`Two texts share the resource name ${entry.name} (${source}).`);
    seenNames.add(entry.name);
  }
  return entries;
}

/**
 * Collects the texts of `eachLanguageKeyPaths` in every language.
 *
 * @param root the repository root.
 * @param languages the languages the apps have.
 * @returns the texts, the same list for each language's file.
 * @throws Error when a key path is missing in a language and isn't on the waiting list.
 */
export function eachLanguageTexts(root: string, languages: readonly string[]): AppText[] {
  const entries: AppText[] = [];
  for (const language of [...languages].sort()) {
    for (const keyPath of eachLanguageKeyPaths) {
      // Step 1: walk down from the file to the text or the group of texts.
      const [fileName = '', ...keys] = keyPath.split('.');
      let node: TranslationNode | undefined = readFilledLocale(
        join(root, localesFolder),
        language,
        fileName,
      );
      for (const key of keys) {
        node = typeof node === 'object' && !Array.isArray(node) ? node[key] : undefined;
      }
      if (node === undefined) throw new Error(`${keyPath} is missing in ${language}.`);
      // Step 2: flatten it under a name that says which language it is in.
      const lastKey = keys.at(-1) ?? fileName;
      flattenGroup(
        { [lastKey]: node },
        [eachLanguageFile, language, fileName, ...keys.slice(0, -1)],
        entries,
      );
    }
  }
  return entries;
}

/**
 * Reads the placeholder order of every English app text.
 *
 * @param root the repository root.
 * @returns the names in order, by resource name.
 */
function englishPlaceholderOrders(root: string): Map<string, string[]> {
  const orders = new Map<string, string[]>();
  const seenNames = new Set<string>();
  for (const fileName of appFiles) {
    const source = `${localesFolder}/${numberingLanguage}/${fileName}.json`;
    if (!existsSync(join(root, source))) continue;
    for (const entry of textsOfFile(root, source, fileName, seenNames)) {
      orders.set(entry.name, placeholderOrder(entry));
    }
  }
  return orders;
}

/**
 * Lists the placeholders of every English app text, for the texts the team changes while the app is
 * out (S1-E16-115): "{{day}}" in such a text has to get the number the app fills it by.
 *
 * @param orders the placeholder names in order, by resource name.
 * @returns the list, one text a line ("inbox__sent=day,name"), and the Kotlin file with its version.
 *   Texts kept on a phone under another version are not used, because their numbers may have moved.
 */
export function placeholderFiles(orders: Map<string, string[]>): Map<string, string> {
  const lines = [...orders]
    .filter(([, names]) => names.length > 0)
    .map(([name, names]) => `${name}=${names.join(',')}\n`);
  const list = lines.join('');
  const version = createHash('sha256').update(list).digest('hex').slice(0, 12);
  const kotlin = [
    '/*',
    ' * The version of composeResources/files/text-placeholders.txt (S1-E16-115).',
    " * Generated by scripts/contracts/app-texts.ts. Don't edit: run npm run apps:texts.",
    ' */',
    'package tech.ghemotoc.ui.teamtexts',
    '',
    '/** Changes when a placeholder of a text gets another number. */',
    `internal const val PLACEHOLDER_VERSION = "${version}"`,
    '',
  ].join('\n');
  return new Map([
    [placeholderFile, list],
    [placeholderVersionFile, kotlin],
  ]);
}

/**
 * Works out every generated file: its path and contents.
 *
 * @param root the repository root.
 * @returns a map from path (relative to the root) to contents.
 * @throws Error when two texts in one language get the same resource name.
 */
export function buildAppTextFiles(root: string): Map<string, string> {
  const files = buildLanguageFiles();
  const orders = englishPlaceholderOrders(root);
  for (const [path, contents] of placeholderFiles(orders)) files.set(path, contents);
  for (const language of appLanguages) {
    const folderName = language === defaultLanguage ? 'values' : `values-${language}`;
    const fileNames = readdirSync(join(root, localesFolder, language))
      .filter((entry) => entry.endsWith('.json'))
      .map((entry) => entry.slice(0, -'.json'.length))
      .sort();
    const seenNames = new Set<string>();
    for (const fileName of appTextFiles(fileNames)) {
      const source = `${localesFolder}/${language}/${fileName}.json`;
      const entries = textsOfFile(root, source, fileName, seenNames);
      files.set(
        `${composeResourcesFolder}/${folderName}/text_${fileName}.xml`,
        stringsFile(source, entries, orders),
      );
    }
    files.set(
      `${composeResourcesFolder}/${folderName}/text_${eachLanguageFile}.xml`,
      stringsFile(`${localesFolder}/*`, eachLanguageTexts(root, appLanguages)),
    );
  }
  const shellTexts = Object.fromEntries(iosShellKeys.map((key) => [key, key]));
  files.set(iosStringCatalog, iosStringCatalogFile(root, appLanguages, shellTexts));
  files.set(iosPermissionCatalog, iosStringCatalogFile(root, appLanguages, iosPermissionKeys));
  for (const [path, contents] of androidLibraryFiles(root, appLanguages)) files.set(path, contents);
  return files;
}

/**
 * Builds Android's files with our words for the texts of its screen library.
 *
 * @param root the repository root.
 * @param languages the languages the apps have.
 * @returns a map from path (relative to the root) to contents.
 * @throws Error when one of our texts is missing in a language.
 */
export function androidLibraryFiles(
  root: string,
  languages: readonly string[],
): Map<string, string> {
  const files = new Map<string, string>();
  for (const language of languages) {
    const texts = Object.entries(androidLibraryKeys).map(([name, key]): AppText => ({
      kind: 'string',
      name,
      text: lookUpText(root, language, key),
    }));
    // Android, unlike Compose, drops a bare apostrophe, so it gets a backslash.
    const contents = stringsFile(`${localesFolder}/${language}`, texts).replace(
      /<string .*/g,
      (line) => line.replace(/'/g, "\\'"),
    );
    const ownFolder = language === defaultLanguage ? 'values' : `values-${language}`;
    const regionFolders = (androidRegionFolders[language] ?? []).map((code) => `values-${code}`);
    for (const folder of [ownFolder, ...regionFolders]) {
      files.set(`${androidResourcesFolder}/${folder}/text_library.xml`, contents);
    }
  }
  return files;
}

/**
 * Finds one text by its i18next name (`common:nav.home`) in a language's locale files.
 *
 * @param root the repository root.
 * @param language the language folder, such as ro.
 * @param key the file, a colon, then the key path with dots.
 * @returns the text.
 * @throws Error when the key is missing or is not a plain text.
 */
export function lookUpText(root: string, language: string, key: string): string {
  const [fileName = '', keyPath = ''] = key.split(':');
  let node: TranslationNode | undefined = readFilledLocale(
    join(root, localesFolder),
    language,
    fileName,
  );
  for (const part of keyPath.split('.')) {
    node = typeof node === 'object' && !Array.isArray(node) ? node[part] : undefined;
  }
  if (typeof node !== 'string')
    throw new Error(`The iPhone shell text ${key} is missing in ${language}.`);
  return node;
}

/**
 * Builds one of the iPhone app's string catalogs.
 * English is the source language, so iOS falls back to it, like the Compose texts.
 *
 * @param root the repository root.
 * @param languages the languages the apps have.
 * @param texts the name iOS looks each text up by, and the text's own i18next name.
 * @returns the catalog's contents.
 */
export function iosStringCatalogFile(
  root: string,
  languages: readonly string[],
  texts: Readonly<Record<string, string>>,
): string {
  const strings: Record<string, unknown> = {};
  for (const [name, key] of Object.entries(texts)) {
    const localizations: Record<string, unknown> = {};
    for (const language of [...languages].sort()) {
      localizations[language] = {
        stringUnit: { state: 'translated', value: lookUpText(root, language, key) },
      };
    }
    strings[name] = { extractionState: 'manual', localizations };
  }
  return `${JSON.stringify({ sourceLanguage: defaultLanguage, strings, version: '1.0' }, null, 2)}\n`;
}

/**
 * Lists the generated text files that are on disk now.
 *
 * @param root the repository root.
 * @returns paths relative to the root.
 */
function existingTextFiles(root: string): string[] {
  const resources = join(root, composeResourcesFolder);
  if (!existsSync(resources)) return [];
  const paths: string[] = [];
  for (const folder of readdirSync(resources).filter((entry) => entry.startsWith('values'))) {
    for (const file of readdirSync(join(resources, folder)).filter((entry) =>
      entry.startsWith('text_'),
    )) {
      paths.push(`${composeResourcesFolder}/${folder}/${file}`);
    }
  }
  return paths;
}

/**
 * Compares the generated files with the ones on disk.
 *
 * @param root the repository root.
 * @returns the paths that differ, are missing or should no longer exist.
 */
export function staleAppTextFiles(root: string): string[] {
  const wanted = buildAppTextFiles(root);
  const stale: string[] = [];
  for (const [path, contents] of wanted) {
    const full = join(root, path);
    if (!existsSync(full) || readFileSync(full, 'utf8') !== contents) stale.push(path);
  }
  for (const path of existingTextFiles(root)) {
    if (!wanted.has(path)) stale.push(path);
  }
  return stale;
}

/**
 * Writes every generated file and removes text files whose locale file is gone.
 *
 * @param root the repository root.
 * @returns how many files were written.
 */
export function writeAppTextFiles(root: string): number {
  const wanted = buildAppTextFiles(root);
  for (const path of existingTextFiles(root)) {
    if (!wanted.has(path)) rmSync(join(root, path));
  }
  for (const [path, contents] of wanted) {
    mkdirSync(join(root, path, '..'), { recursive: true });
    writeFileSync(join(root, path), contents);
  }
  return wanted.size;
}

/** Runs from the command line: `--check` only compares, otherwise it writes. */
function main(): void {
  const root = process.cwd();
  if (process.argv.includes('--check')) {
    const stale = staleAppTextFiles(root);
    if (stale.length > 0) {
      console.error(
        `The app texts don't match the locale files. Run npm run apps:texts.\n${stale.join('\n')}`,
      );
      process.exit(1);
    }
    console.log('The app texts match the locale files.');
    return;
  }
  console.log(`Wrote ${writeAppTextFiles(root)} app text files.`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
