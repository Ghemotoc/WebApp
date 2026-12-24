/**
 * The interface words the server writes into a page's first HTML, for the languages besides English
 * and Romanian: titles, descriptions and headings that search engines read (story S1-E18-02).
 *
 * How a new language gets its search words: add one line to pageTextsByLanguage below, with these
 * files of the language. Nothing else changes. Take only the named part of the four large files, so
 * the server's own size stays small:
 *
 *   import { website as swedishWebsite } from '../src/locales/sv/common.json';
 *   import { promptsPage as swedishPrompts } from '../src/locales/sv/hub.json';
 *   import { storyPage as swedishStoryPage } from '../src/locales/sv/reading.json';
 *   import { categories as swedishCategories } from '../src/locales/sv/writing.json';
 *   …
 *   sv: {
 *     discovery: swedishDiscovery, forums: swedishForums, contact: swedishContact,
 *     searchPages: swedishSearchPages, seo: swedishSeo,
 *     common: { website: swedishWebsite },
 *     hub: { promptsPage: swedishPrompts },
 *     reading: { storyPage: swedishStoryPage },
 *     writing: { categories: swedishCategories },
 *   },
 *
 * page-texts.test.ts fails when a language has its files and no line here, so a finished translation
 * can't be left out. A text the translation doesn't have yet is in English, never in Romanian.
 * Who calls it: the head files in server/ (app-page-head.ts, list-page-head.ts, saved-search-head.ts,
 * list-page-data.ts, help-home-head.ts, legal-head.ts). What it calls:
 * src/lib/otherLanguageTexts.ts, which the word files shared with the screens read too.
 */
import { website as swedishWebsite } from '../src/locales/sv/common.json';
import swedishContact from '../src/locales/sv/contact.json';
import swedishDiscovery from '../src/locales/sv/discovery.json';
import swedishForums from '../src/locales/sv/forums.json';
import { promptsPage as swedishPrompts } from '../src/locales/sv/hub.json';
import { storyPage as swedishStoryPage } from '../src/locales/sv/reading.json';
import swedishSearchPages from '../src/locales/sv/searchPages.json';
import swedishSeo from '../src/locales/sv/seo.json';
import { categories as swedishCategories } from '../src/locales/sv/writing.json';
import { website as norwegianWebsite } from '../src/locales/nb/common.json';
import norwegianContact from '../src/locales/nb/contact.json';
import norwegianDiscovery from '../src/locales/nb/discovery.json';
import norwegianForums from '../src/locales/nb/forums.json';
import { promptsPage as norwegianPrompts } from '../src/locales/nb/hub.json';
import { storyPage as norwegianStoryPage } from '../src/locales/nb/reading.json';
import norwegianSearchPages from '../src/locales/nb/searchPages.json';
import norwegianSeo from '../src/locales/nb/seo.json';
import { categories as norwegianCategories } from '../src/locales/nb/writing.json';
import { website as danishWebsite } from '../src/locales/da/common.json';
import danishContact from '../src/locales/da/contact.json';
import danishDiscovery from '../src/locales/da/discovery.json';
import danishForums from '../src/locales/da/forums.json';
import { promptsPage as danishPrompts } from '../src/locales/da/hub.json';
import { storyPage as danishStoryPage } from '../src/locales/da/reading.json';
import danishSearchPages from '../src/locales/da/searchPages.json';
import danishSeo from '../src/locales/da/seo.json';
import { categories as danishCategories } from '../src/locales/da/writing.json';
import { website as germanWebsite } from '../src/locales/de/common.json';
import germanContact from '../src/locales/de/contact.json';
import germanDiscovery from '../src/locales/de/discovery.json';
import germanForums from '../src/locales/de/forums.json';
import { promptsPage as germanPrompts } from '../src/locales/de/hub.json';
import { storyPage as germanStoryPage } from '../src/locales/de/reading.json';
import germanSearchPages from '../src/locales/de/searchPages.json';
import germanSeo from '../src/locales/de/seo.json';
import { categories as germanCategories } from '../src/locales/de/writing.json';
import { website as frenchWebsite } from '../src/locales/fr/common.json';
import frenchContact from '../src/locales/fr/contact.json';
import frenchDiscovery from '../src/locales/fr/discovery.json';
import frenchForums from '../src/locales/fr/forums.json';
import { promptsPage as frenchPrompts } from '../src/locales/fr/hub.json';
import { storyPage as frenchStoryPage } from '../src/locales/fr/reading.json';
import frenchSearchPages from '../src/locales/fr/searchPages.json';
import frenchSeo from '../src/locales/fr/seo.json';
import { categories as frenchCategories } from '../src/locales/fr/writing.json';
import { website as spanishWebsite } from '../src/locales/es/common.json';
import spanishContact from '../src/locales/es/contact.json';
import spanishDiscovery from '../src/locales/es/discovery.json';
import spanishForums from '../src/locales/es/forums.json';
import { promptsPage as spanishPrompts } from '../src/locales/es/hub.json';
import { storyPage as spanishStoryPage } from '../src/locales/es/reading.json';
import spanishSearchPages from '../src/locales/es/searchPages.json';
import spanishSeo from '../src/locales/es/seo.json';
import { categories as spanishCategories } from '../src/locales/es/writing.json';
import { website as italianWebsite } from '../src/locales/it/common.json';
import italianContact from '../src/locales/it/contact.json';
import italianDiscovery from '../src/locales/it/discovery.json';
import italianForums from '../src/locales/it/forums.json';
import { promptsPage as italianPrompts } from '../src/locales/it/hub.json';
import { storyPage as italianStoryPage } from '../src/locales/it/reading.json';
import italianSearchPages from '../src/locales/it/searchPages.json';
import italianSeo from '../src/locales/it/seo.json';
import { categories as italianCategories } from '../src/locales/it/writing.json';
import { website as portugueseWebsite } from '../src/locales/pt/common.json';
import portugueseContact from '../src/locales/pt/contact.json';
import portugueseDiscovery from '../src/locales/pt/discovery.json';
import portugueseForums from '../src/locales/pt/forums.json';
import { promptsPage as portuguesePrompts } from '../src/locales/pt/hub.json';
import { storyPage as portugueseStoryPage } from '../src/locales/pt/reading.json';
import portugueseSearchPages from '../src/locales/pt/searchPages.json';
import portugueseSeo from '../src/locales/pt/seo.json';
import { categories as portugueseCategories } from '../src/locales/pt/writing.json';
import {
  rememberLanguageTexts,
  textsInLanguage,
  type LanguageTexts,
} from '../src/lib/otherLanguageTexts';
import type { InterfaceLanguage } from '../src/schemas/interfaceLanguages';

/** The text files the first HTML reads, in one language. */
export interface PageTexts extends LanguageTexts {
  /** Discover's title, heading and introduction. */
  discovery: object;
  /** The forums list's. */
  forums: object;
  /** Contact us. */
  contact: object;
  /** The sentences of the list pages, Search and a series. */
  searchPages: object;
  /** The extra words in a search title. */
  seo: object;
  /** common.json, its "website" part: the help centre. */
  common: object;
  /** hub.json, its "promptsPage" part: the writing prompts' page (S1-E11-107). */
  hub: object;
  /** reading.json, its "storyPage" part: the word for Read in a page's breadcrumbs. */
  reading: object;
  /** writing.json, its "categories" part: the names of the forms. */
  writing: object;
}

/** A language with search words of its own here. English and Romanian are in the head files. */
type OtherLanguage = Exclude<InterfaceLanguage, 'en' | 'ro'>;

/** Every language besides English and Romanian that has its words. */
export const pageTextsByLanguage: Partial<Record<OtherLanguage, PageTexts>> = {
  // Swedish (S1-E18-05).
  sv: {
    discovery: swedishDiscovery,
    forums: swedishForums,
    contact: swedishContact,
    searchPages: swedishSearchPages,
    seo: swedishSeo,
    common: { website: swedishWebsite },
    hub: { promptsPage: swedishPrompts },
    reading: { storyPage: swedishStoryPage },
    writing: { categories: swedishCategories },
  },
  // Norwegian (S1-E18-06).
  nb: {
    discovery: norwegianDiscovery,
    forums: norwegianForums,
    contact: norwegianContact,
    searchPages: norwegianSearchPages,
    seo: norwegianSeo,
    common: { website: norwegianWebsite },
    hub: { promptsPage: norwegianPrompts },
    reading: { storyPage: norwegianStoryPage },
    writing: { categories: norwegianCategories },
  },
  // Danish (S1-E18-07).
  da: {
    discovery: danishDiscovery,
    forums: danishForums,
    contact: danishContact,
    searchPages: danishSearchPages,
    seo: danishSeo,
    common: { website: danishWebsite },
    hub: { promptsPage: danishPrompts },
    reading: { storyPage: danishStoryPage },
    writing: { categories: danishCategories },
  },
  // German (S1-E18-08).
  de: {
    discovery: germanDiscovery,
    forums: germanForums,
    contact: germanContact,
    searchPages: germanSearchPages,
    seo: germanSeo,
    common: { website: germanWebsite },
    hub: { promptsPage: germanPrompts },
    reading: { storyPage: germanStoryPage },
    writing: { categories: germanCategories },
  },
  // French (S1-E18-09).
  fr: {
    discovery: frenchDiscovery,
    forums: frenchForums,
    contact: frenchContact,
    searchPages: frenchSearchPages,
    seo: frenchSeo,
    common: { website: frenchWebsite },
    hub: { promptsPage: frenchPrompts },
    reading: { storyPage: frenchStoryPage },
    writing: { categories: frenchCategories },
  },
  // Spanish (S1-E18-10).
  es: {
    discovery: spanishDiscovery,
    forums: spanishForums,
    contact: spanishContact,
    searchPages: spanishSearchPages,
    seo: spanishSeo,
    common: { website: spanishWebsite },
    hub: { promptsPage: spanishPrompts },
    reading: { storyPage: spanishStoryPage },
    writing: { categories: spanishCategories },
  },
  // Italian (S1-E18-11).
  it: {
    discovery: italianDiscovery,
    forums: italianForums,
    contact: italianContact,
    searchPages: italianSearchPages,
    seo: italianSeo,
    common: { website: italianWebsite },
    hub: { promptsPage: italianPrompts },
    reading: { storyPage: italianStoryPage },
    writing: { categories: italianCategories },
  },
  // Portuguese (S1-E18-12).
  pt: {
    discovery: portugueseDiscovery,
    forums: portugueseForums,
    contact: portugueseContact,
    searchPages: portugueseSearchPages,
    seo: portugueseSeo,
    common: { website: portugueseWebsite },
    hub: { promptsPage: portuguesePrompts },
    reading: { storyPage: portugueseStoryPage },
    writing: { categories: portugueseCategories },
  },
};

// The words are remembered once, when the server starts, for every page after it.
for (const [language, texts] of Object.entries(pageTextsByLanguage)) {
  rememberLanguageTexts(language, texts);
}

/**
 * Whether the server has words of its own in a language.
 *
 * @param language - the page's language ("sv")
 * @returns true for English, Romanian and every language in pageTextsByLanguage
 */
export function hasPageTexts(language: string): boolean {
  return language === 'en' || language === 'ro' || Object.hasOwn(pageTextsByLanguage, language);
}

/**
 * One text file in a page's language, for the head files in this folder. It is the same reader the
 * screens use; the head files take it from here, so the words above are always remembered first.
 */
export const pageTextsIn = textsInLanguage;
