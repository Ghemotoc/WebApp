/**
 * Loads the interface text of the language someone reads in, and only that one (the reader speed
 * fix, Builder queue, 21 Nov 2026: "load only the active language"; Romanian too since SPEED-3,
 * S1-E4-13, 23 Dec 2026).
 *
 * Why: every page used to download the Romanian AND the English text files on its first load,
 * while a reader only ever sees one language at a time. First English was split off; Romanian
 * stayed in every first load, about 30 KB that most visitors never read. Now both are files of
 * their own and arrive:
 *   - before the first screen, in the language the visit starts in (main.tsx waits for
 *     loadInterfaceLanguage(), and /start-files.js has asked for the files by then; SPEED-2);
 *   - when someone switches language later: loadTextBeforeSwitching() makes changeLanguage()
 *     download the file first and finish once it is in, so no screen shows half one language.
 * A missing key no longer has the other language to fall back on, so `npm run i18n:check` (every
 * key in both languages, checked on every pull request) is what keeps keys off the screen.
 * Tests register both languages up front (src/test/setup.ts calls registerPreloadedLanguage()), so
 * a test can still make an instance in either at once.
 * Who uses it: src/lib/i18n.ts (createI18n reads the registry and wraps changeLanguage) and
 * src/main.tsx. What it calls: the two files in src/lib/first-text/, each a built file of its own.
 */
import type { i18n as I18nInstance, ResourceLanguage } from 'i18next';

/**
 * The namespaces every page needs, and the ad slot's, because the chapter reader shows one. The
 * other features' text loads with their screens (namespace-translations), the writer's card and
 * the library's included: a reader meets those only further down, so their text stays out of the
 * first download (the reader's script budget, e2e/reader-performance.spec.ts).
 */
export const firstTextNamespaces = [
  'common',
  'legal',
  'account',
  'writing',
  'reading',
  'ads',
] as const;

/** The two languages with files here. Swedish, Danish and Norwegian read English (MARKETS-2a). */
type LanguageWithFiles = 'ro' | 'en';

/** A language's first text: one tree of texts per namespace, none left out. */
type FirstText = Record<(typeof firstTextNamespaces)[number], Record<string, unknown>>;

/** Downloads a language's text file; each is a built file of its own (src/lib/first-text/). */
const firstTextOf: Record<LanguageWithFiles, () => Promise<{ firstText: FirstText }>> = {
  ro: () => import('@/lib/first-text/romanianFirstText'),
  en: () => import('@/lib/first-text/englishFirstText'),
};

/** Languages whose files are already here, by language code (filled by tests and by loading). */
const preloadedLanguages: Record<string, ResourceLanguage> = {};

/**
 * Remembers a language's text so every instance made afterwards has it at once.
 *
 * @param language - the language code, for example "en"
 * @param resources - its namespaces, for example { common: {...}, reading: {...} }
 */
export function registerPreloadedLanguage(language: string, resources: ResourceLanguage): void {
  preloadedLanguages[language] = { ...preloadedLanguages[language], ...resources };
}

/**
 * The languages registered so far, for createI18n's starting resources.
 *
 * @returns a copy per language, so one instance adding or removing a namespace never changes what
 *   the next instance starts with (the namespace texts themselves are shared, never copied deeply)
 */
export function preloadedResources(): Record<string, ResourceLanguage> {
  const copy: Record<string, ResourceLanguage> = {};
  for (const [language, resources] of Object.entries(preloadedLanguages)) {
    copy[language] = { ...resources };
  }
  return copy;
}

/**
 * Which language's files an interface language reads.
 *
 * @param language - the interface language
 * @returns "ro" for Romanian; "en" for English and for Swedish, Danish and Norwegian, whose missing
 *   keys fall back to it (MARKETS-2a)
 */
function languageWithFilesFor(language: string): LanguageWithFiles {
  return language === 'ro' ? 'ro' : 'en';
}

/**
 * Makes sure a language's text is here before a screen draws in it.
 *
 * @param language - the interface language
 * @returns once the files are in (at once when they were loaded before)
 * Errors: a failed download rejects; main.tsx then tries the other language.
 */
export async function loadInterfaceLanguage(language: string): Promise<void> {
  // Step 1: files loaded before need nothing more.
  const wanted = languageWithFilesFor(language);
  if (preloadedLanguages[wanted] !== undefined) return;
  // Step 2: download the file, then keep its text for every instance.
  const { firstText } = await firstTextOf[wanted]();
  registerPreloadedLanguage(wanted, firstText);
}

/**
 * Adds a language's text to one instance, after downloading it if this is the first time.
 *
 * @param instance - the translation instance about to switch language
 * @param language - the interface language it switches to
 * @returns once every namespace loaded here is in the instance
 * Errors: a failed download rejects, and the instance keeps the language it had.
 */
async function addTextTo(instance: I18nInstance, language: string): Promise<void> {
  // Step 1: download the text once per visit (at once when it is here already).
  await loadInterfaceLanguage(language);
  // Step 2: add each namespace this instance doesn't have yet. Deep, without overwriting, so a
  // feature's own text and the admins' overrides stay as they are.
  const wanted = languageWithFilesFor(language);
  for (const [namespace, text] of Object.entries(preloadedLanguages[wanted] ?? {})) {
    if (!instance.hasResourceBundle(wanted, namespace)) {
      instance.addResourceBundle(wanted, namespace, text, true, false);
    }
  }
}

/**
 * Makes an instance's changeLanguage() fetch the new language's text before it switches, so every
 * caller (the language menu, the account's language, the website's address) gets the whole language
 * at once and no screen shows half one language.
 *
 * Why not an i18next backend: with one, i18next counts every bundled namespace a feature adds
 * later (namespace-translations) as "not loaded yet", and those screens would show their keys.
 *
 * @param instance - the instance createI18n just made
 */
export function loadTextBeforeSwitching(instance: I18nInstance): void {
  const switchLanguage = instance.changeLanguage.bind(instance);
  instance.changeLanguage = async (language, callback) => {
    if (language !== undefined) await addTextTo(instance, language);
    return switchLanguage(language, callback);
  };
}
