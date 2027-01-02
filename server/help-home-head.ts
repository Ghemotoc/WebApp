/**
 * Search and share words for the help centre's own page, "/<country>/<language>/help" and the
 * older "/help" (bundle SEO-FIX-1; Search Console, 4 Dec 2026).
 *
 * Why it exists: Google reported "/ro/ro/help" as "Duplicate without user-selected canonical".
 * Every help page and the home page already went out with their own title, description, canonical
 * link and hreflang links (server/website-head.ts), but the help centre itself went out as the
 * bare app page: the product name as its title, no canonical link and no words. To a crawler it
 * looked the same as every other empty app page, so Google picked one of them on its own.
 * The help centre's heading and description are interface text, not CMS words: HelpCentrePage
 * reads website.help.heading from the ro and en locale files, and website.help.intro is the
 * description search engines show (the page's lilac band has no lead under the heading since
 * NEWLOOK-12b, board J25), so this file reads those keys. Staff overrides of interface text (S1-E11-18) aren't read here:
 * the app lays them over these words as soon as it starts, and the head only needs the default.
 * Another open language reads its own words from server/page-texts.ts, and English ones until they
 * are there (S1-E18-02), as the app does.
 * Who calls it: fetchWebsiteHead() in server/website-head.ts, for the 'help_home' address.
 * What it calls: server/page-texts.ts, for the languages besides English and Romanian.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishCommon from '../src/locales/en/common.json';
import romanianCommon from '../src/locales/ro/common.json';
import type { WebsitePlace } from '../src/lib/websitePlace';
import { hasPageTexts, pageTextsIn } from './page-texts.ts';

/** The part of a locale file's website words this page reads. */
interface HelpCentreWords {
  eyebrow: string;
  heading: string;
  intro: string;
}

/**
 * What the head tags carry for the help centre. The same shape as WebsiteHead in
 * server/website-head.ts, written out here so the two files don't import each other.
 */
export interface HelpHomeHead {
  title: string;
  tabTitle: string;
  description: string;
  language: string;
  isHidden: boolean;
  homeExtras: null;
  /** The name of its link picture (server/page-pictures.ts). */
  picture: 'help';
  visible: { heading: string; paragraphs: string[] };
}

/**
 * Picks the locale words for a language, English for one without words of its own (the app falls
 * back to English the same way).
 *
 * @param language - the place's language ("ro", "en", "sv")
 * @returns the language code the words are in and the words
 */
export function helpCentreWordsFor(language: string): { code: string; words: HelpCentreWords } {
  const { website } = pageTextsIn(language, 'common', { en: englishCommon, ro: romanianCommon });
  // The words' own language: a language with nothing written yet reads English words.
  return { code: hasPageTexts(language) ? language : 'en', words: website.help };
}

/**
 * Builds the help centre's head for one place.
 *
 * @param place - the country and language the page is read at
 * @returns the head: the tab title is the same word the app's own tab shows ("Help", "Ajutor"),
 *   the share title is the page's heading, the description is its introduction, and the heading
 *   and introduction also go into the first HTML as real text (as GROWTH-1 does for help pages)
 * Errors: none.
 */
export function helpHomeHead(place: WebsitePlace): HelpHomeHead {
  // Step 1: the words in the place's language (English when there is no locale file for it).
  const { code, words } = helpCentreWordsFor(place.language);
  // Step 2: the head. The help centre is always listed: staff have no switch to hide it.
  return {
    title: words.heading,
    tabTitle: words.eyebrow,
    description: words.intro,
    language: code,
    isHidden: false,
    homeExtras: null,
    picture: 'help',
    visible: { heading: words.heading, paragraphs: [words.intro] },
  };
}
