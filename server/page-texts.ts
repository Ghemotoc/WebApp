/**
 * The interface words the server writes into a page's first HTML, for the languages besides English
 * and Romanian: titles, descriptions and headings that search engines read (story S1-E18-02).
 *
 * How a new language gets its search words: add one line to pageTextsByLanguage below, with these
 * files of the language. Nothing else changes. Take only the named part of a large file, so the
 * server's own size stays small. The Swedish lines below show every file, the link previews' words
 * included (S1-E18-35); for example:
 *
 *   import { website as swedishWebsite } from '../src/locales/sv/common.json';
 *   import { promptsPage as swedishPrompts } from '../src/locales/sv/hub.json';
 *   import { storyPage as swedishStoryPage } from '../src/locales/sv/reading.json';
 *   import { categories as swedishCategories } from '../src/locales/sv/writing.json';
 *   …
 *   sv: {
 *     discovery: swedishDiscovery, forums: swedishForums, contact: swedishContact,
 *     searchPages: swedishSearchPages, seo: swedishSeo,
 *     common: { nav: swedishNav, shell: swedishShell, website: swedishWebsite },
 *     hub: { promptsPage: swedishPrompts },
 *     reading: { storyPage: swedishStoryPage, storyFooter: swedishStoryFooter },
 *     writing: { categories: swedishCategories },
 *     …
 *   },
 *
 * page-texts.test.ts fails when a language has its files and no line here, so a finished translation
 * can't be left out. A text the translation doesn't have yet is in English, never in Romanian.
 * Who calls it: the head files in server/ (app-page-head.ts, list-page-head.ts, saved-search-head.ts,
 * list-page-data.ts, help-home-head.ts, legal-head.ts, link-preview.ts, profile-head.ts, space-head.ts,
 * join-head.ts, series-head.ts). What it calls:
 * src/lib/otherLanguageTexts.ts, which the word files shared with the screens read too.
 */
import { signIn as swedishSignIn, signUp as swedishSignUp } from '../src/locales/sv/auth.json';
import swedishAuthorNames from '../src/locales/sv/authorNames.json';
import {
  nav as swedishNav,
  shell as swedishShell,
  website as swedishWebsite,
} from '../src/locales/sv/common.json';
import swedishContact from '../src/locales/sv/contact.json';
import swedishDiscovery from '../src/locales/sv/discovery.json';
import swedishForums from '../src/locales/sv/forums.json';
import { promptsPage as swedishPrompts } from '../src/locales/sv/hub.json';
import { pageDescription as swedishCardPageDescription } from '../src/locales/sv/linkCards.json';
import { questions as swedishNameQuestions } from '../src/locales/sv/names.json';
import swedishPromptLibrary from '../src/locales/sv/prompts.json';
import swedishPageHeads from '../src/locales/sv/pageHeads.json';
import swedishPageNumbers from '../src/locales/sv/pageNumbers.json';
import {
  storyFooter as swedishStoryFooter,
  storyPage as swedishStoryPage,
} from '../src/locales/sv/reading.json';
import swedishSearchPages from '../src/locales/sv/searchPages.json';
import swedishSeo from '../src/locales/sv/seo.json';
import {
  intro as swedishSpacesIntro,
  title as swedishSpacesTitle,
} from '../src/locales/sv/spaces.json';
import { linkPreview as swedishLinkPreview } from '../src/locales/sv/sharedLink.json';
import { categories as swedishCategories } from '../src/locales/sv/writing.json';
import { signIn as norwegianSignIn, signUp as norwegianSignUp } from '../src/locales/nb/auth.json';
import norwegianAuthorNames from '../src/locales/nb/authorNames.json';
import {
  nav as norwegianNav,
  shell as norwegianShell,
  website as norwegianWebsite,
} from '../src/locales/nb/common.json';
import norwegianContact from '../src/locales/nb/contact.json';
import norwegianDiscovery from '../src/locales/nb/discovery.json';
import norwegianForums from '../src/locales/nb/forums.json';
import { promptsPage as norwegianPrompts } from '../src/locales/nb/hub.json';
import { pageDescription as norwegianCardPageDescription } from '../src/locales/nb/linkCards.json';
import { questions as norwegianNameQuestions } from '../src/locales/nb/names.json';
import norwegianPromptLibrary from '../src/locales/nb/prompts.json';
import norwegianPageHeads from '../src/locales/nb/pageHeads.json';
import norwegianPageNumbers from '../src/locales/nb/pageNumbers.json';
import {
  storyFooter as norwegianStoryFooter,
  storyPage as norwegianStoryPage,
} from '../src/locales/nb/reading.json';
import norwegianSearchPages from '../src/locales/nb/searchPages.json';
import norwegianSeo from '../src/locales/nb/seo.json';
import {
  intro as norwegianSpacesIntro,
  title as norwegianSpacesTitle,
} from '../src/locales/nb/spaces.json';
import { linkPreview as norwegianLinkPreview } from '../src/locales/nb/sharedLink.json';
import { categories as norwegianCategories } from '../src/locales/nb/writing.json';
import { signIn as danishSignIn, signUp as danishSignUp } from '../src/locales/da/auth.json';
import danishAuthorNames from '../src/locales/da/authorNames.json';
import {
  nav as danishNav,
  shell as danishShell,
  website as danishWebsite,
} from '../src/locales/da/common.json';
import danishContact from '../src/locales/da/contact.json';
import danishDiscovery from '../src/locales/da/discovery.json';
import danishForums from '../src/locales/da/forums.json';
import { promptsPage as danishPrompts } from '../src/locales/da/hub.json';
import { pageDescription as danishCardPageDescription } from '../src/locales/da/linkCards.json';
import { questions as danishNameQuestions } from '../src/locales/da/names.json';
import danishPromptLibrary from '../src/locales/da/prompts.json';
import danishPageHeads from '../src/locales/da/pageHeads.json';
import danishPageNumbers from '../src/locales/da/pageNumbers.json';
import {
  storyFooter as danishStoryFooter,
  storyPage as danishStoryPage,
} from '../src/locales/da/reading.json';
import danishSearchPages from '../src/locales/da/searchPages.json';
import danishSeo from '../src/locales/da/seo.json';
import {
  intro as danishSpacesIntro,
  title as danishSpacesTitle,
} from '../src/locales/da/spaces.json';
import { linkPreview as danishLinkPreview } from '../src/locales/da/sharedLink.json';
import { categories as danishCategories } from '../src/locales/da/writing.json';
import { signIn as germanSignIn, signUp as germanSignUp } from '../src/locales/de/auth.json';
import germanAuthorNames from '../src/locales/de/authorNames.json';
import {
  nav as germanNav,
  shell as germanShell,
  website as germanWebsite,
} from '../src/locales/de/common.json';
import germanContact from '../src/locales/de/contact.json';
import germanDiscovery from '../src/locales/de/discovery.json';
import germanForums from '../src/locales/de/forums.json';
import { promptsPage as germanPrompts } from '../src/locales/de/hub.json';
import { pageDescription as germanCardPageDescription } from '../src/locales/de/linkCards.json';
import { questions as germanNameQuestions } from '../src/locales/de/names.json';
import germanPromptLibrary from '../src/locales/de/prompts.json';
import germanPageHeads from '../src/locales/de/pageHeads.json';
import germanPageNumbers from '../src/locales/de/pageNumbers.json';
import {
  storyFooter as germanStoryFooter,
  storyPage as germanStoryPage,
} from '../src/locales/de/reading.json';
import germanSearchPages from '../src/locales/de/searchPages.json';
import germanSeo from '../src/locales/de/seo.json';
import {
  intro as germanSpacesIntro,
  title as germanSpacesTitle,
} from '../src/locales/de/spaces.json';
import { linkPreview as germanLinkPreview } from '../src/locales/de/sharedLink.json';
import { categories as germanCategories } from '../src/locales/de/writing.json';
import { signIn as frenchSignIn, signUp as frenchSignUp } from '../src/locales/fr/auth.json';
import frenchAuthorNames from '../src/locales/fr/authorNames.json';
import {
  nav as frenchNav,
  shell as frenchShell,
  website as frenchWebsite,
} from '../src/locales/fr/common.json';
import frenchContact from '../src/locales/fr/contact.json';
import frenchDiscovery from '../src/locales/fr/discovery.json';
import frenchForums from '../src/locales/fr/forums.json';
import { promptsPage as frenchPrompts } from '../src/locales/fr/hub.json';
import { pageDescription as frenchCardPageDescription } from '../src/locales/fr/linkCards.json';
import { questions as frenchNameQuestions } from '../src/locales/fr/names.json';
import frenchPromptLibrary from '../src/locales/fr/prompts.json';
import frenchPageHeads from '../src/locales/fr/pageHeads.json';
import frenchPageNumbers from '../src/locales/fr/pageNumbers.json';
import {
  storyFooter as frenchStoryFooter,
  storyPage as frenchStoryPage,
} from '../src/locales/fr/reading.json';
import frenchSearchPages from '../src/locales/fr/searchPages.json';
import frenchSeo from '../src/locales/fr/seo.json';
import {
  intro as frenchSpacesIntro,
  title as frenchSpacesTitle,
} from '../src/locales/fr/spaces.json';
import { linkPreview as frenchLinkPreview } from '../src/locales/fr/sharedLink.json';
import { categories as frenchCategories } from '../src/locales/fr/writing.json';
import { signIn as spanishSignIn, signUp as spanishSignUp } from '../src/locales/es/auth.json';
import spanishAuthorNames from '../src/locales/es/authorNames.json';
import {
  nav as spanishNav,
  shell as spanishShell,
  website as spanishWebsite,
} from '../src/locales/es/common.json';
import spanishContact from '../src/locales/es/contact.json';
import spanishDiscovery from '../src/locales/es/discovery.json';
import spanishForums from '../src/locales/es/forums.json';
import { promptsPage as spanishPrompts } from '../src/locales/es/hub.json';
import { pageDescription as spanishCardPageDescription } from '../src/locales/es/linkCards.json';
import { questions as spanishNameQuestions } from '../src/locales/es/names.json';
import spanishPromptLibrary from '../src/locales/es/prompts.json';
import spanishPageHeads from '../src/locales/es/pageHeads.json';
import spanishPageNumbers from '../src/locales/es/pageNumbers.json';
import {
  storyFooter as spanishStoryFooter,
  storyPage as spanishStoryPage,
} from '../src/locales/es/reading.json';
import spanishSearchPages from '../src/locales/es/searchPages.json';
import spanishSeo from '../src/locales/es/seo.json';
import {
  intro as spanishSpacesIntro,
  title as spanishSpacesTitle,
} from '../src/locales/es/spaces.json';
import { linkPreview as spanishLinkPreview } from '../src/locales/es/sharedLink.json';
import { categories as spanishCategories } from '../src/locales/es/writing.json';
import { signIn as italianSignIn, signUp as italianSignUp } from '../src/locales/it/auth.json';
import italianAuthorNames from '../src/locales/it/authorNames.json';
import {
  nav as italianNav,
  shell as italianShell,
  website as italianWebsite,
} from '../src/locales/it/common.json';
import italianContact from '../src/locales/it/contact.json';
import italianDiscovery from '../src/locales/it/discovery.json';
import italianForums from '../src/locales/it/forums.json';
import { promptsPage as italianPrompts } from '../src/locales/it/hub.json';
import { pageDescription as italianCardPageDescription } from '../src/locales/it/linkCards.json';
import { questions as italianNameQuestions } from '../src/locales/it/names.json';
import italianPromptLibrary from '../src/locales/it/prompts.json';
import italianPageHeads from '../src/locales/it/pageHeads.json';
import italianPageNumbers from '../src/locales/it/pageNumbers.json';
import {
  storyFooter as italianStoryFooter,
  storyPage as italianStoryPage,
} from '../src/locales/it/reading.json';
import italianSearchPages from '../src/locales/it/searchPages.json';
import italianSeo from '../src/locales/it/seo.json';
import {
  intro as italianSpacesIntro,
  title as italianSpacesTitle,
} from '../src/locales/it/spaces.json';
import { linkPreview as italianLinkPreview } from '../src/locales/it/sharedLink.json';
import { categories as italianCategories } from '../src/locales/it/writing.json';
import {
  signIn as portugueseSignIn,
  signUp as portugueseSignUp,
} from '../src/locales/pt/auth.json';
import portugueseAuthorNames from '../src/locales/pt/authorNames.json';
import {
  nav as portugueseNav,
  shell as portugueseShell,
  website as portugueseWebsite,
} from '../src/locales/pt/common.json';
import portugueseContact from '../src/locales/pt/contact.json';
import portugueseDiscovery from '../src/locales/pt/discovery.json';
import portugueseForums from '../src/locales/pt/forums.json';
import { promptsPage as portuguesePrompts } from '../src/locales/pt/hub.json';
import { pageDescription as portugueseCardPageDescription } from '../src/locales/pt/linkCards.json';
import { questions as portugueseNameQuestions } from '../src/locales/pt/names.json';
import portuguesePromptLibrary from '../src/locales/pt/prompts.json';
import portuguesePageHeads from '../src/locales/pt/pageHeads.json';
import portuguesePageNumbers from '../src/locales/pt/pageNumbers.json';
import {
  storyFooter as portugueseStoryFooter,
  storyPage as portugueseStoryPage,
} from '../src/locales/pt/reading.json';
import portugueseSearchPages from '../src/locales/pt/searchPages.json';
import portugueseSeo from '../src/locales/pt/seo.json';
import {
  intro as portugueseSpacesIntro,
  title as portugueseSpacesTitle,
} from '../src/locales/pt/spaces.json';
import { linkPreview as portugueseLinkPreview } from '../src/locales/pt/sharedLink.json';
import { categories as portugueseCategories } from '../src/locales/pt/writing.json';
import romanianAuthorNames from '../src/locales/ro/authorNames.json';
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
  /** spaces.json, two texts: the title and lead line of the list of spaces (S1-E18-40). */
  spaces: object;
  /**
   * common.json, three parts: "website" (the help centre), and "nav" and "shell" (the words of the
   * top bar's and the footer's links, S1-E5-35).
   */
  common: object;
  /** hub.json, its "promptsPage" part: the writing prompts' page (S1-E11-107). */
  hub: object;
  /**
   * reading.json, two parts: "storyPage" (the word for Read in a page's breadcrumbs) and
   * "storyFooter" (the sentence about a story, S1-E18-35).
   */
  reading: object;
  /** writing.json, its "categories" part: the names of the forms. */
  writing: object;
  /** sharedLink.json, its "linkPreview" part: a shared story's words in a chat (S1-E18-35). */
  sharedLink: object;
  /** linkCards.json, its "pageDescription" part: the line under a shared thread (S1-E18-35). */
  linkCards: object;
  /** Joining, an invite and logging in: their titles and descriptions (S1-E18-35). */
  pageHeads: object;
  /** The page numbers of a story list (S1-E5-35). */
  pageNumbers: object;
  /** auth.json, the headings of the sign-up and log-in pages (S1-E18-35). */
  auth: object;
  /** What stands for a classic's unknown author, "Traditional" (S1-E18-35). */
  authorNames: object;
  /** names.json, its "questions" part: the questions under the names for characters (S1-E3-28). */
  names: object;
  /** prompts.json: the library of writing prompts (S1-E11-129). */
  prompts: object;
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
    spaces: { title: swedishSpacesTitle, intro: swedishSpacesIntro },
    common: { nav: swedishNav, shell: swedishShell, website: swedishWebsite },
    hub: { promptsPage: swedishPrompts },
    reading: { storyPage: swedishStoryPage, storyFooter: swedishStoryFooter },
    writing: { categories: swedishCategories },
    sharedLink: { linkPreview: swedishLinkPreview },
    linkCards: { pageDescription: swedishCardPageDescription },
    pageHeads: swedishPageHeads,
    pageNumbers: swedishPageNumbers,
    auth: { signUp: swedishSignUp, signIn: swedishSignIn },
    authorNames: swedishAuthorNames,
    names: { questions: swedishNameQuestions },
    prompts: swedishPromptLibrary,
  },
  // Norwegian (S1-E18-06).
  nb: {
    discovery: norwegianDiscovery,
    forums: norwegianForums,
    contact: norwegianContact,
    searchPages: norwegianSearchPages,
    seo: norwegianSeo,
    spaces: { title: norwegianSpacesTitle, intro: norwegianSpacesIntro },
    common: { nav: norwegianNav, shell: norwegianShell, website: norwegianWebsite },
    hub: { promptsPage: norwegianPrompts },
    reading: { storyPage: norwegianStoryPage, storyFooter: norwegianStoryFooter },
    writing: { categories: norwegianCategories },
    sharedLink: { linkPreview: norwegianLinkPreview },
    linkCards: { pageDescription: norwegianCardPageDescription },
    pageHeads: norwegianPageHeads,
    pageNumbers: norwegianPageNumbers,
    auth: { signUp: norwegianSignUp, signIn: norwegianSignIn },
    authorNames: norwegianAuthorNames,
    names: { questions: norwegianNameQuestions },
    prompts: norwegianPromptLibrary,
  },
  // Danish (S1-E18-07).
  da: {
    discovery: danishDiscovery,
    forums: danishForums,
    contact: danishContact,
    searchPages: danishSearchPages,
    seo: danishSeo,
    spaces: { title: danishSpacesTitle, intro: danishSpacesIntro },
    common: { nav: danishNav, shell: danishShell, website: danishWebsite },
    hub: { promptsPage: danishPrompts },
    reading: { storyPage: danishStoryPage, storyFooter: danishStoryFooter },
    writing: { categories: danishCategories },
    sharedLink: { linkPreview: danishLinkPreview },
    linkCards: { pageDescription: danishCardPageDescription },
    pageHeads: danishPageHeads,
    pageNumbers: danishPageNumbers,
    auth: { signUp: danishSignUp, signIn: danishSignIn },
    authorNames: danishAuthorNames,
    names: { questions: danishNameQuestions },
    prompts: danishPromptLibrary,
  },
  // German (S1-E18-08).
  de: {
    discovery: germanDiscovery,
    forums: germanForums,
    contact: germanContact,
    searchPages: germanSearchPages,
    seo: germanSeo,
    spaces: { title: germanSpacesTitle, intro: germanSpacesIntro },
    common: { nav: germanNav, shell: germanShell, website: germanWebsite },
    hub: { promptsPage: germanPrompts },
    reading: { storyPage: germanStoryPage, storyFooter: germanStoryFooter },
    writing: { categories: germanCategories },
    sharedLink: { linkPreview: germanLinkPreview },
    linkCards: { pageDescription: germanCardPageDescription },
    pageHeads: germanPageHeads,
    pageNumbers: germanPageNumbers,
    auth: { signUp: germanSignUp, signIn: germanSignIn },
    authorNames: germanAuthorNames,
    names: { questions: germanNameQuestions },
    prompts: germanPromptLibrary,
  },
  // French (S1-E18-09).
  fr: {
    discovery: frenchDiscovery,
    forums: frenchForums,
    contact: frenchContact,
    searchPages: frenchSearchPages,
    seo: frenchSeo,
    spaces: { title: frenchSpacesTitle, intro: frenchSpacesIntro },
    common: { nav: frenchNav, shell: frenchShell, website: frenchWebsite },
    hub: { promptsPage: frenchPrompts },
    reading: { storyPage: frenchStoryPage, storyFooter: frenchStoryFooter },
    writing: { categories: frenchCategories },
    sharedLink: { linkPreview: frenchLinkPreview },
    linkCards: { pageDescription: frenchCardPageDescription },
    pageHeads: frenchPageHeads,
    pageNumbers: frenchPageNumbers,
    auth: { signUp: frenchSignUp, signIn: frenchSignIn },
    authorNames: frenchAuthorNames,
    names: { questions: frenchNameQuestions },
    prompts: frenchPromptLibrary,
  },
  // Spanish (S1-E18-10).
  es: {
    discovery: spanishDiscovery,
    forums: spanishForums,
    contact: spanishContact,
    searchPages: spanishSearchPages,
    seo: spanishSeo,
    spaces: { title: spanishSpacesTitle, intro: spanishSpacesIntro },
    common: { nav: spanishNav, shell: spanishShell, website: spanishWebsite },
    hub: { promptsPage: spanishPrompts },
    reading: { storyPage: spanishStoryPage, storyFooter: spanishStoryFooter },
    writing: { categories: spanishCategories },
    sharedLink: { linkPreview: spanishLinkPreview },
    linkCards: { pageDescription: spanishCardPageDescription },
    pageHeads: spanishPageHeads,
    pageNumbers: spanishPageNumbers,
    auth: { signUp: spanishSignUp, signIn: spanishSignIn },
    authorNames: spanishAuthorNames,
    names: { questions: spanishNameQuestions },
    prompts: spanishPromptLibrary,
  },
  // Italian (S1-E18-11).
  it: {
    discovery: italianDiscovery,
    forums: italianForums,
    contact: italianContact,
    searchPages: italianSearchPages,
    seo: italianSeo,
    spaces: { title: italianSpacesTitle, intro: italianSpacesIntro },
    common: { nav: italianNav, shell: italianShell, website: italianWebsite },
    hub: { promptsPage: italianPrompts },
    reading: { storyPage: italianStoryPage, storyFooter: italianStoryFooter },
    writing: { categories: italianCategories },
    sharedLink: { linkPreview: italianLinkPreview },
    linkCards: { pageDescription: italianCardPageDescription },
    pageHeads: italianPageHeads,
    pageNumbers: italianPageNumbers,
    auth: { signUp: italianSignUp, signIn: italianSignIn },
    authorNames: italianAuthorNames,
    names: { questions: italianNameQuestions },
    prompts: italianPromptLibrary,
  },
  // Portuguese (S1-E18-12).
  pt: {
    discovery: portugueseDiscovery,
    forums: portugueseForums,
    contact: portugueseContact,
    searchPages: portugueseSearchPages,
    seo: portugueseSeo,
    spaces: { title: portugueseSpacesTitle, intro: portugueseSpacesIntro },
    common: { nav: portugueseNav, shell: portugueseShell, website: portugueseWebsite },
    hub: { promptsPage: portuguesePrompts },
    reading: { storyPage: portugueseStoryPage, storyFooter: portugueseStoryFooter },
    writing: { categories: portugueseCategories },
    sharedLink: { linkPreview: portugueseLinkPreview },
    linkCards: { pageDescription: portugueseCardPageDescription },
    pageHeads: portuguesePageHeads,
    pageNumbers: portuguesePageNumbers,
    auth: { signUp: portugueseSignUp, signIn: portugueseSignIn },
    authorNames: portugueseAuthorNames,
    names: { questions: portugueseNameQuestions },
    prompts: portuguesePromptLibrary,
  },
};

// The words are remembered once, when the server starts, for every page after it. Romanian's texts are
// in the head files; only what stands for a classic's unknown author is asked for by name here
// (src/lib/classicAuthorName.ts; S1-E18-35).
rememberLanguageTexts('ro', { authorNames: romanianAuthorNames });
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
