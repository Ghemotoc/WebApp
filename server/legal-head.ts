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
 * - the description: the document's opening words, shortened at a word to about 155 characters;
 * - the canonical link, <html lang> and the share tags;
 * - in the first HTML: the title and every paragraph of the text as plain words (no Markdown,
 *   no links), the same words LegalCentrePage shows.
 * Language: the newest live Romanian version, as the interface opens in Romanian for everyone
 * (CLAUDE.md, decided 17 Oct 2026); English when the document has no Romanian version yet.
 * Who calls it: functions/legal/[document].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST table legal_document_versions with the public anon key (its
 * policy shows visitors only versions already published), and the shared tag writers in
 * server/website-head.ts and server/link-preview.ts. If the database can't be reached the page
 * still goes out, unchanged; an unknown document says noindex.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import { searchTitleExtras } from '../src/lib/searchTitleWords';
import { plainWordsOf, shortenedAtWord } from '../src/lib/searchWords';
import {
  injectIntoHead,
  injectIntoRoot,
  siteNameOf,
  type DatabaseSettings,
} from './link-preview.ts';
import { readForPage, standInPage } from './page-read.ts';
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
export interface LegalHeadHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The newest live version of a document, or null when there is none. */
  findHead: (slug: string) => Promise<LegalHead | null>;
}

/** The longest description search results show in full (about 155 characters). */
const DESCRIPTION_LIMIT = 155;

/** The most paragraphs the first HTML carries, so a very long document stays a sensible size. */
const PARAGRAPH_LIMIT = 300;

/** A document slug as the database keeps them: lower-case letters, digits and "-" or "_". */
const documentSlugPattern = /^[a-z0-9][a-z0-9_-]{0,59}$/;

/**
 * Reads a legal document's slug from a path.
 *
 * @param pathname - the request's path, for example "/legal/terms"
 * @returns the slug, or null for any other path ("/legal" alone forwards to the terms in the app)
 */
export function parseLegalAddress(pathname: string): string | null {
  const match = /^\/legal\/([^/]+)\/?$/.exec(pathname);
  const slug = match?.[1] ?? '';
  return documentSlugPattern.test(slug) ? slug : null;
}

/** The shape one row of the REST answer has. */
interface LegalVersionRow {
  title?: string;
  body_markdown?: string;
  language?: string;
}

/**
 * Asks the database for a document's newest live version in Romanian, or in English.
 *
 * @param settings - the Supabase address and public anon key
 * @param slug - the document's slug
 * @returns the head, or null when the document has no live version
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchLegalHead(
  settings: DatabaseSettings,
  slug: string,
): Promise<LegalHead | null> {
  // Step 1: the live versions of the document, newest first (the policy hides later ones).
  const query = new URLSearchParams({
    select: 'title,body_markdown,language,legal_documents!inner(slug)',
    'legal_documents.slug': `eq.${slug}`,
    language: 'in.(ro,en)',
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
  // Step 2: the newest Romanian version, else the newest English one.
  const rows = (await response.json()) as LegalVersionRow[];
  const row = rows.find((version) => version.language === 'ro') ?? rows[0];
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
 * The document's paragraphs as plain words: each block between blank lines, its Markdown marks
 * removed (src/lib/searchWords.ts), empty ones left out.
 *
 * @param markdown - the document's text
 * @returns the paragraphs, at most PARAGRAPH_LIMIT
 */
export function legalParagraphs(markdown: string): string[] {
  return markdown
    .split(/\n\s*\n/)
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
  // The description is the opening words; a document that starts with its own title skips it.
  const opening = paragraphs.find((paragraph) => paragraph.replace(/\.$/, '') !== head.title) ?? '';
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
 * Answers a request for /legal/<document> with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the document
 * @returns the page with its tags and words; noindex for a document with no live version;
 *   unchanged when the database can't be reached or for any other address
 */
export async function handleLegalPage(request: Request, host: LegalHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a legal address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const slug = parseLegalAddress(url.pathname);
  if (slug === null || !page.ok) return page;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the document; when the database can't be reached, the page still loads, unchanged.
  let head: LegalHead | null;
  try {
    head = await host.findHead(slug);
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
  const website = legalWebsiteHead(head);
  const tags = websiteHeadTags(website, {
    url: `${url.origin}/legal/${slug}`,
    siteName,
    origin: url.origin,
  });
  const title = documentTitleOf(website, siteName, searchTitleExtras('legal', website.language));
  const titled = withMarkedTitle(withLanguage(html, website.language), title, siteName);
  const changed = injectIntoHead(titled, null, tags);
  const withWords = injectIntoRoot(changed, visibleWordsHtml(website.visible, siteName));
  return new Response(withWords, { status: page.status, headers });
}
