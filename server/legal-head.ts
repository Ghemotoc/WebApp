/**
 * Search and share words for the legal pages at "/legal/<document>": the terms, the privacy
 * notice, the community guidelines and the rest of the legal centre (bundle SEO-FIX-5).
 *
 * Why it exists: Bing Webmaster Tools (14 Dec 2026) flagged titles under 50 characters and pages
 * with too few words, and these pages went out as the bare app page (the product's name as the
 * title, about 25 words of footer). Their words are the published legal text itself, so this
 * handler writes it into the first HTML, where crawlers that never run JavaScript read it.
 * What it writes:
 * - the title: the document's title, words for the legal pages and the site's name, about 50 to
 *   60 characters (src/lib/searchTitle.ts, SEO-FIX-4): "Termeni și condiții · Reguli, drepturi
 *   și date · SiteName";
 * - the description: the document's first sentences after its headings ("In short"), shortened at a
 *   word to about 155 characters;
 * - the canonical link, the hreflang links to the other language, <html lang> and the share tags;
 * - in the first HTML: the title and every paragraph of the text as plain words (no Markdown,
 *   no links), the same words LegalCentrePage shows: the operator's name, address and email filled
 *   in from the brand config, and no drafting notes (S1-E14-10). The words sit between Cloudflare's
 *   "email_off" marks, so the contact email stays readable without JavaScript (S1-E14-20).
 * Language: the address's own, English at "/legal/terms" and Romanian at "/ro/legal/terms", as on
 * the other app pages (LANG-2; S1-E14-10, 23 Dec 2026), and every other open language behind its
 * code (S1-E18-02). A document without a version in that language goes out in English and names the
 * plain address as its own, so search engines list the English text once.
 * "/legal/cookies" was never a document: it forwards for good to the privacy notice's cookies
 * section (LEGAL, 23 Dec 2026).
 * Who calls it: functions/legal/[document].ts and server/language-pages-function.ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST table legal_document_versions with the public anon key (its
 * policy shows visitors only versions already published), and the shared tag writers in
 * server/website-head.ts and server/link-preview.ts. If the database can't be reached the page
 * still goes out, unchanged; an unknown document says noindex.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import type { Brand } from '../src/config/brand';
import { fillBrandTokensPlain } from '../src/features/legal/lib/fillBrandTokens';
import { withoutDraftingNotes } from '../src/features/legal/lib/parseLegalDocument';
import { searchTitleExtras } from '../src/lib/searchTitleWords';
import { plainWordsOf, shortenedAtWord } from '../src/lib/searchWords';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import {
  injectIntoHead,
  injectIntoRoot,
  siteNameOf,
  type DatabaseSettings,
} from './link-preview.ts';
import { readForPage, standInPage } from './page-read.ts';
// Remembers the other languages' title words, which searchTitleExtras() reads.
import './page-texts.ts';
import {
  documentTitleOf,
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';

/** One live version of a legal document, as the head needs it. */
export interface LegalHead {
  /** The document's slug ("terms"). */
  slug: string;
  title: string;
  /** The text, in the safe Markdown subset the legal centre shows. */
  bodyMarkdown: string;
  /** The version's language ("ro", "en"). */
  language: string;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface LegalHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The newest live version of a document in a language, or null when there is none. */
  findHead: (slug: string, language: AppPageLanguage) => Promise<LegalHead | null>;
  /** The operator, addresses and emails that fill the text's {{…}} tokens (src/config/brand.ts). */
  brand: Brand;
}

/** A legal document's address: which document, in which language. */
export interface LegalAddress {
  slug: string;
  language: AppPageLanguage;
}

/** The longest description search results show in full (about 155 characters). */
const DESCRIPTION_LIMIT = 155;

/** The most paragraphs the first HTML carries, so a very long document stays a sensible size. */
const PARAGRAPH_LIMIT = 300;

/** A document slug as the database keeps them: lower-case letters, digits and "-" or "_". */
const documentSlugPattern = /^[a-z0-9][a-z0-9_-]{0,59}$/;

/** The address people try for cookies, and the section of the privacy notice that answers it. */
const COOKIES_SLUG = 'cookies';
const COOKIES_SECTION = '/legal/privacy#section-7';

/** A block that is only a heading ("## In short"), which says nothing by itself. */
const headingBlockPattern = /^#{1,6}\s[^\n]*$/;

/**
 * Reads a legal document's slug and language from a path.
 *
 * @param pathname - the request's path, for example "/legal/terms" or "/ro/legal/terms"
 * @returns the document and its language, or null for any other path ("/legal" alone forwards to
 *   the terms in the app)
 */
export function parseLegalAddress(pathname: string): LegalAddress | null {
  const address = appPageAddressOf(pathname);
  if (address === null) return null;
  const slug = /^\/legal\/([^/]+)\/?$/.exec(address.path)?.[1] ?? '';
  return documentSlugPattern.test(slug) ? { slug, language: address.language } : null;
}

/** The shape one row of the REST answer has. */
interface LegalVersionRow {
  title?: string;
  body_markdown?: string;
  language?: string;
}

/**
 * Asks the database for a document's newest live version in a language, or in English.
 *
 * @param settings - the Supabase address and public anon key
 * @param slug - the document's slug
 * @param language - the address's language
 * @returns the head, or null when the document has no live version
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchLegalHead(
  settings: DatabaseSettings,
  slug: string,
  language: AppPageLanguage,
): Promise<LegalHead | null> {
  // Step 1: the live versions of the document, newest first (the policy hides later ones).
  const query = new URLSearchParams({
    select: 'title,body_markdown,language,legal_documents!inner(slug)',
    'legal_documents.slug': `eq.${slug}`,
    language: `in.(${[...new Set([language, 'en'])].join(',')})`,
    order: 'published_at.desc',
  });
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/legal_document_versions?${query}`,
    {
      headers: { apikey: settings.anonKey, Authorization: `Bearer ${settings.anonKey}` },
    },
  );
  if (!response.ok) throw new Error(`legal_document_versions answered ${response.status}`);
  // Step 2: the newest version in the address's language, else the newest English one.
  const rows = (await response.json()) as LegalVersionRow[];
  const row =
    rows.find((version) => version.language === language) ??
    rows.find((version) => version.language === 'en');
  if (row === undefined || typeof row.title !== 'string' || typeof row.body_markdown !== 'string') {
    return null;
  }
  return {
    slug,
    title: row.title,
    bodyMarkdown: row.body_markdown,
    language: row.language ?? 'en',
  };
}

/**
 * The document's blocks between blank lines, without the drafters' notes.
 *
 * @param markdown - the document's text
 * @returns the blocks, still in Markdown
 */
function blocksOf(markdown: string): string[] {
  return withoutDraftingNotes(markdown).split(/\n\s*\n/);
}

/**
 * The document's paragraphs as plain words: each block between blank lines, its Markdown marks
 * removed (src/lib/searchWords.ts), empty ones and the drafters' notes left out.
 *
 * @param markdown - the document's text
 * @returns the paragraphs, at most PARAGRAPH_LIMIT
 */
export function legalParagraphs(markdown: string): string[] {
  return blocksOf(markdown)
    .map((block) => plainWordsOf(block))
    .filter((words) => words !== '')
    .slice(0, PARAGRAPH_LIMIT);
}

/**
 * The website head for a legal page: titles, description, language and visible words.
 *
 * @param head - the document's live version
 * @returns the head the shared tag writers take
 */
export function legalWebsiteHead(head: LegalHead): WebsiteHead {
  const paragraphs = legalParagraphs(head.bodyMarkdown);
  // The description is the first real sentence: not the document's own title, and not a heading
  // such as "In short", which every document starts with, in whatever language.
  const opening =
    blocksOf(head.bodyMarkdown)
      .filter((block) => !headingBlockPattern.test(block.trim()))
      .map((block) => plainWordsOf(block))
      .find((words) => words !== '' && words.replace(/\.$/, '') !== head.title) ?? '';
  return {
    title: head.title,
    tabTitle: head.title,
    description: shortenedAtWord(opening, DESCRIPTION_LIMIT),
    language: head.language,
    isHidden: false,
    homeExtras: null,
    visible: { heading: head.title, paragraphs },
  };
}

/**
 * The cookies address forwards for good to the section that answers it, in the same language. The
 * address has no site in front, so it stays on whichever site was asked.
 *
 * @param language - the address's language
 * @returns a 301 to the privacy notice's cookies section
 */
function cookiesForward(language: AppPageLanguage): Response {
  const headers = { Location: appPagePathIn(language, COOKIES_SECTION) };
  return new Response(null, { status: 301, headers });
}

/**
 * Fills the brand's names and addresses into a document, as plain words.
 *
 * @param head - the document's live version
 * @param brand - the brand's values, with the site's name as index.html carries it
 * @returns the document with every {{…}} token filled in
 */
function withBrandValues(head: LegalHead, brand: Brand): LegalHead {
  return {
    ...head,
    title: fillBrandTokensPlain(head.title, brand),
    bodyMarkdown: fillBrandTokensPlain(head.bodyMarkdown, brand),
  };
}

/**
 * Asks Cloudflare to leave the email addresses in a piece of HTML as they are.
 *
 * Cloudflare hides every address it finds behind "[email protected]" and a script that puts it
 * back, so a reader or a search engine without JavaScript never sees how to write to us. The
 * contact point has to be easy to find (Digital Services Act, art. 11 and 12; story S1-E14-20).
 * These two comments are Cloudflare's own way to switch that off for one part of a page, and the
 * rest of the site keeps its setting.
 *
 * @param html - the HTML that may hold an email address
 * @returns the same HTML between the two marks
 */
function withReadableEmails(html: string): string {
  return `<!--email_off-->${html}<!--/email_off-->`;
}

/**
 * Answers a request for /legal/<document> or /ro/legal/<document> with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the document
 * @returns the page with its tags and words; a forward for the cookies address; noindex for a
 *   document with no live version; unchanged when the database can't be reached or for any other
 *   address
 */
export async function handleLegalPage(request: Request, host: LegalHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a legal address goes out as it is.
  const url = new URL(request.url);
  const address = parseLegalAddress(url.pathname);
  if (address?.slug === COOKIES_SLUG) return cookiesForward(address.language);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  if (address === null || !page.ok) return page;
  // A closed language's address leads to the plain one (S1-E18-02).
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the document; when the database can't be reached, the page still loads, unchanged.
  let head: LegalHead | null;
  try {
    head = await host.findHead(address.slug, address.language);
  } catch {
    console.warn('Legal head: the database could not be reached; the page went out without tags.');
    return standInPage(html, page.status, headers);
  }
  // Step 3: no such document: nothing to list.
  if (head === null) {
    headers.set('X-Robots-Tag', 'noindex');
    return new Response(injectIntoHead(html, null, '<meta name="robots" content="noindex">'), {
      status: page.status,
      headers,
    });
  }
  // Step 4: the tags, the title and the words.
  const siteName = siteNameOf(html);
  const website = legalWebsiteHead(withBrandValues(head, { ...host.brand, productName: siteName }));
  const path = `/legal/${address.slug}`;
  const tags = websiteHeadTags(website, {
    // The text's own language: English words at "/sv/legal/terms" belong to "/legal/terms".
    url: `${url.origin}${appPagePathIn(head.language, path)}`,
    siteName,
    origin: url.origin,
    ...(head.language === address.language
      ? { alternates: appPageAlternates(url.origin, path, openLanguages) }
      : {}),
  });
  const title = documentTitleOf(website, siteName, searchTitleExtras('legal', website.language));
  const titled = withMarkedTitle(withLanguage(html, website.language), title, siteName);
  const changed = injectIntoHead(titled, null, tags);
  const words = withReadableEmails(visibleWordsHtml(website.visible, siteName));
  const withWords = injectIntoRoot(changed, words);
  return new Response(withWords, { status: page.status, headers });
}
