/**
 * The structured data of a list page (SEO-PASS-1, 18 Dec 2026): a genre, mood, category, tag or
 * saved-search page says in schema.org what it is, a collection of stories on the website, with
 * its newest stories as a list and its place under Read as breadcrumbs.
 *
 * Why: search engines and AI search read structured data to tell what a page is and how it sits in
 * the site (Enge, Spencer and Stricchiola, 2023, on structured data; Gotch, 2026, on one entity
 * told the same way everywhere). The page points at the website the home page already describes
 * (`${home}#website`, server/website-head.ts homeExtraTags), so every list belongs to one entity.
 *
 * Who calls it: listPageResponse() in server/list-page-head.ts, only for a page search engines may
 * list. What it calls: server/page-texts.ts for the breadcrumb's middle word in the page's language.
 */
import englishReading from '../src/locales/en/reading.json';
import romanianReading from '../src/locales/ro/reading.json';
import { appPagePathIn } from './app-page-language.ts';
import { pageTextsIn } from './page-texts.ts';

/** What the structured data needs from the list page. */
export interface ListPageData {
  /** The page's one heading ("Sad poems and verse", "Romance"). */
  heading: string;
  /** The page's meta description. */
  description: string;
  /** The page's language ("en", "ro"). */
  language: string;
  /** The page's path in no language ("/discover/g/romance"). */
  path: string;
  /** The newest listed stories, as the first HTML links them. */
  stories: { title: string; slug: string }[];
}

/**
 * The page's JSON-LD script tag: a CollectionPage with an ItemList of its stories and a
 * BreadcrumbList (Home, Read, the page).
 *
 * @param page - the list's heading, description, language, path and stories
 * @param site - the site's name and origin
 * @returns one script tag; "<" is escaped so no name can close it
 */
export function listPageDataTag(
  page: ListPageData,
  site: { siteName: string; origin: string },
): string {
  // Step 1: the addresses, each in the page's own language (LANG-2).
  const home = `${site.origin}/`;
  const pageUrl = `${site.origin}${appPagePathIn(page.language, page.path)}`;
  const readUrl = `${site.origin}${appPagePathIn(page.language, '/discover')}`;
  const readWord = pageTextsIn(page.language, 'reading', {
    en: englishReading,
    ro: romanianReading,
  }).storyPage.breadcrumbDiscover;
  // Step 2: the stories in the order the page lists them; story pages carry no language prefix.
  const items = page.stories.map((story, index) => ({
    '@type': 'ListItem',
    position: index + 1,
    url: `${site.origin}/s/${encodeURIComponent(story.slug)}`,
    name: story.title,
  }));
  // Step 3: the page, its list and its breadcrumbs, tied to the website's @id.
  const data = {
    '@context': 'https://schema.org',
    '@type': 'CollectionPage',
    '@id': `${pageUrl}#page`,
    name: page.heading,
    description: page.description,
    url: pageUrl,
    inLanguage: page.language,
    isPartOf: { '@id': `${home}#website` },
    mainEntity: { '@type': 'ItemList', numberOfItems: items.length, itemListElement: items },
    breadcrumb: {
      '@type': 'BreadcrumbList',
      itemListElement: [
        { '@type': 'ListItem', position: 1, name: site.siteName, item: home },
        { '@type': 'ListItem', position: 2, name: readWord, item: readUrl },
        { '@type': 'ListItem', position: 3, name: page.heading, item: pageUrl },
      ],
    },
  };
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  return `<script type="application/ld+json">${json}</script>`;
}
