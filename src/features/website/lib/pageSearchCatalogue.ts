/**
 * The public pages listed in "Page titles and descriptions" on Staff › Website › Search and
 * sharing before anyone writes words for them (bundle SEO-META-1).
 *
 * Why it exists: these pages have their titles and descriptions made automatically and no editor
 * of their own, so staff need to see them listed to know they can change them. Genre, tag,
 * category and legal pages are many and change as the site grows, so staff add those by their
 * address; once saved, they are listed too.
 * Who calls it: PageSearchWordsSection.
 * What it calls: pageSearchAddressOf; the names are in the websiteAdmin locale files
 * (pageSearch.pages.*).
 */
import { pageSearchAddressOf } from '@/lib/pageSearchAddress';

/** One fixed page: its saved address and the key of its name. */
export interface CataloguePage {
  path: string;
  nameKey: string;
}

/** The fixed pages, in the order the site's menus show them. */
export const pageSearchCatalogue: readonly CataloguePage[] = [
  { path: '/discover', nameKey: 'discover' },
  { path: '/forums', nameKey: 'forums' },
  { path: '/help', nameKey: 'help' },
  { path: '/contact', nameKey: 'contact' },
  { path: '/sign-up', nameKey: 'signUp' },
  { path: '/sign-in', nameKey: 'signIn' },
  { path: '/legal/terms', nameKey: 'terms' },
  { path: '/legal/privacy', nameKey: 'privacy' },
  { path: '/legal/guidelines', nameKey: 'guidelines' },
];

/** The languages staff write search words in: English (the main language) and Romanian. */
export const pageSearchLanguages = ['en', 'ro'] as const;

/**
 * Every address the list shows: the fixed pages first, then any other saved or newly added
 * address, by address.
 *
 * @param savedPaths - the addresses that have saved words
 * @param addedPaths - addresses staff added in this visit, not saved yet
 * @returns the addresses, each once
 */
export function listedPagePaths(
  savedPaths: readonly string[],
  addedPaths: readonly string[],
): string[] {
  const fixed = pageSearchCatalogue.map((page) => page.path);
  const others = [...new Set([...savedPaths, ...addedPaths])]
    .filter((path) => !fixed.includes(path))
    .sort();
  return [...fixed, ...others];
}

/**
 * The name key of a fixed page, or null for any other address (the list shows its address alone).
 *
 * @param path - the saved address
 * @returns the key under pageSearch.pages, or null
 */
export function catalogueNameKeyOf(path: string): string | null {
  return pageSearchCatalogue.find((page) => page.path === path)?.nameKey ?? null;
}

/**
 * Reads what staff typed into an address's saved form: a whole link or a path both work.
 *
 * @param typed - the field's text
 * @returns the saved form, or '' for an empty field
 * @throws TypeError for a link that isn't a real address (AddPageAddress says so)
 */
export function addressFromTyped(typed: string): string {
  const text = typed.trim();
  if (text === '') return '';
  // A whole link: only its path counts.
  const path = /^https?:\/\//i.test(text) ? new URL(text).pathname : text;
  return pageSearchAddressOf(path.startsWith('/') ? path : `/${path}`);
}

/** One field's two possible texts: staff's saved words and the page's automatic words. */
export interface PageSearchFieldWords {
  /** Staff's saved words, or an empty string. */
  saved: string;
  /** The page's automatic words in this language, or an empty string. */
  automatic: string;
}

/**
 * The text a field opens with: staff's saved words, else the page's automatic words
 * (SEO-META-1b; Robert, 15 Dec 2026: the fields should be prefilled).
 *
 * @param words - the field's saved and automatic words
 * @returns the starting text
 */
export function startingText(words: PageSearchFieldWords): string {
  return words.saved !== '' ? words.saved : words.automatic;
}

/**
 * Whether a field opens with the automatic words rather than saved ones.
 *
 * @param words - the field's saved and automatic words
 * @returns true when the automatic words fill it
 */
export function opensWithAutomatic(words: PageSearchFieldWords): boolean {
  return words.saved === '' && words.automatic !== '';
}

/**
 * What Save sends for one field: an automatic text staff left as it was goes out empty, so the
 * page keeps following its automatic words (a renamed genre, a new count) instead of freezing
 * them; anything else is stored as typed.
 *
 * @param typed - the field's text now
 * @param words - the field's saved and automatic words
 * @returns the text to store ("" keeps the automatic words)
 */
export function wordsToStore(typed: string, words: PageSearchFieldWords): string {
  if (words.saved === '' && typed.trim() === words.automatic.trim()) return '';
  return typed;
}
