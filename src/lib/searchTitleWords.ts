/**
 * The extra title words for each kind of public page, in the page's language (bundles SEO-FIX-4
 * and SEO-FIX-5): "Help for writers and readers" after a help page's title, "De citit gratuit"
 * after a category's name and its form words (SEARCHWORDS-1).
 *
 * Why it is its own file: the words come from the two locale files, and keeping them apart from
 * fitSearchTitle() (src/lib/searchTitle.ts) means a screen that only needs the rule, the chapter
 * reader, doesn't download them.
 * The words are interface text in src/locales/<language>/seo.json (CLAUDE.md rule 4), read here
 * directly because the server has no i18next. Staff overrides of interface text (S1-E11-18) don't
 * reach them: they are search words, not words on the screen.
 * Who calls it: the server's head writers (server/website-head.ts, app-page-head.ts,
 * list-page-head.ts, legal-head.ts, profile-head.ts), useSearchTitle() and Staff › Website ›
 * Search and sharing (src/features/website/lib/searchPageReport.ts).
 * What it calls: the two locale files, and otherLanguageTexts.ts for every other language
 * (S1-E18-02).
 */
import englishSeo from '../locales/en/seo.json';
import romanianSeo from '../locales/ro/seo.json';
import { textsInLanguage } from './otherLanguageTexts';

/** The kinds of public page that get extra words in their title. */
export type SearchTitleKind = keyof typeof englishSeo.titleExtras;

/**
 * The extra words for one kind of page, in the page's language (English for any language without
 * its own words yet).
 *
 * @param kind - the kind of page ("help_page", "discover" …)
 * @param language - the page's language code ("ro", "en")
 * @returns the extra parts, most useful first; empty for a kind with none. A kind with a shorter
 *   form in titleExtrasShort (SEO-FIX-5: categories) gets it second, so a long page name such as
 *   "Non-ficțiune" still gets words when the full form would run past 60 characters; when the
 *   full form fits, the short one no longer does and fitSearchTitle() leaves it out.
 */
export function searchTitleExtras(kind: SearchTitleKind, language: string): string[] {
  // Step 1: the words in the page's language; English for a text it doesn't have.
  const seo = textsInLanguage(language, 'seo', { en: englishSeo, ro: romanianSeo });
  // Step 2: the full words, then the short form when the kind has one.
  const shortForms: Partial<Record<SearchTitleKind, string>> = seo.titleExtrasShort;
  return [seo.titleExtras[kind], shortForms[kind] ?? ''].filter((extra) => extra !== '');
}
