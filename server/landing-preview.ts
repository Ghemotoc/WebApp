/**
 * Link previews for shared landing pages at /c/<name> (story S1-E11-14 criterion 13; bundle
 * CONTESTS-13a2c).
 *
 * Why it exists: a contest or campaign page is shared on WhatsApp, Instagram and in social posts,
 * and those apps read the page's HTML without running its JavaScript. For every /c/<name> address
 * this handler takes the app's index.html, asks landing_page() what a visitor who isn't logged in
 * sees (only the live version, never a draft) and writes into the page's <head> the title, the
 * description and the Open Graph and Twitter tags: the hero's title and introduction, in Romanian
 * (the interface opens in Romanian for everyone, decided 17 Oct 2026), and the page's drawn link
 * card (NEWLOOK-13b, board P05, from landing_link_card()) or, while none is drawn, a plain picture
 * in the page's theme colour. Staff's search title and description (S1-E11-38) win over the hero's words,
 * and a canonical link names the page's one address. A live page is indexable unless staff hid it
 * from search engines; an unknown, archived or not yet live address gets noindex. If the database can't be reached, the page goes out unchanged.
 * LANG-1 (Robert, 17 Dec 2026): the address names only its language. "/c/<name>" is the English
 * page and "/ro/c/<name>" the Romanian one. S1-E18-21: "/sv/c/<name>" is the Swedish one when the
 * page has every text in Swedish; until then it shows the English page and names the plain address
 * (LOCALISE-2), as the page itself does. Each sets <html lang> and names itself as canonical, so search engines list one
 * address per language. The hero's title and introduction also go into the first
 * HTML as real text (as GROWTH-1 does for the home and help pages), so a crawler that never runs
 * JavaScript doesn't see an empty page. S1-E11-92: the text of every other block follows them
 * (server/landing-words.ts), and the head names the page in each of its languages
 * (hreflang).
 * Who calls it: functions/c/[[path]].ts on Cloudflare Pages, and server/pages-functions-plugin.ts
 * locally (npm run dev, npm run preview and the end-to-end tests).
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/landing_page and landing_link_card with
 * the public anon key,
 * the shared helpers in server/link-preview.ts, and src/lib/searchWords.ts for the words (shared
 * with Staff › Website › Search and sharing, S1-E11-39).
 * Never logged: the request, the visitor or any page text (CLAUDE.md rule 12).
 */
import { fitSearchTitle } from '../src/lib/searchTitle';
import {
  escapeHtml,
  injectIntoHead,
  injectIntoRoot,
  linkCardFrom,
  linkCardTags,
  siteNameOf,
  type DatabaseSettings,
  type LinkCard,
} from './link-preview.ts';
import { appPageAlternates } from './app-page-language.ts';
import { landingPartsHtml, landingTextParts, type LandingTextPart } from './landing-words.ts';
import { missingPageAnswer } from './missing-page.ts';
import { linkPreviewPalette } from './link-preview-palette.ts';
import { readForPage, standInPage } from './page-read.ts';
import { fetchClassicsCount, withoutTokens } from './website-head.ts';
import {
  classicsCountToken,
  fillClassicsCount,
} from '../src/features/landing-pages/lib/classicsCount.ts';
import {
  landingBlocksOf,
  landingPageWords,
  textOf,
  type LandingBlockForWords,
  type LandingLanguage,
} from '../src/lib/searchWords';
import { landingLanguageShown, landingPageArguments } from '../src/lib/landingPageRead.ts';
import { homePathFor, isRestingPagePath } from '../src/lib/restingPages';
import {
  fallbackPlace,
  pageLanguageOf,
  pathAtPlace,
  pathWithoutPlace,
} from '../src/lib/websitePlace';
import { interfaceLanguageOf, isInterfaceLanguage } from '../src/schemas/interfaceLanguages.ts';

/** What a landing page's preview shows. */
export interface LandingPreview {
  title: string;
  description: string;
  /** One of the link preview colours: the page's theme. */
  colour: string;
  /** True when staff asked search engines not to list the page (S1-E11-38). */
  isHidden: boolean;
  /**
   * The hero's own title and introduction in the page's language (never staff's search fields),
   * written into the first HTML as real text (SEO-FIX-1), and the text of the blocks under it
   * (S1-E11-92). Missing in older callers and tests.
   */
  visible?: { heading: string; intro: string; parts?: LandingTextPart[] };
  /**
   * The page's drawn link card in this language (NEWLOOK-13b, board P05), or null (or left out)
   * while none is drawn, and the preview keeps the plain colour square.
   */
  card?: LinkCard | null;
  /**
   * The languages the page can be read in, for its addresses (S1-E18-21). Left out by older callers
   * and tests: Romanian and English, which every page has.
   */
  languages?: string[];
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface LandingLinkHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The preview for a page's name in one of its languages, or null when there is none. */
  findPreview: (slug: string, language: LandingLanguage) => Promise<LandingPreview | null>;
}

/** The size of the pictures in public/link-previews/ (scripts/make-link-preview-images.ts). */
const PREVIEW_IMAGE_SIDE = 400;

/** Landing page names: lower-case letters, digits and hyphens (landing_page_slug_problem()). */
const landingSlugPattern = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

/**
 * Reads a landing page's name from a path.
 *
 * @param pathname - the request's path, for example "/c/concursul-de-toamna" (English) or
 *   "/ro/c/concursul-de-toamna" (the language in front, LANG-1)
 * @returns the name, or null for any other path
 */
export function parseLandingAddress(pathname: string): string | null {
  const parts = pathWithoutPlace(pathname.replace(/\/+$/, '')).split('/');
  // parts[0] is the empty text before the first slash; parts[1] must be "c".
  if (parts[1] !== 'c' || parts.length !== 3) return null;
  const slug = parts[2] ?? '';
  return landingSlugPattern.test(slug) ? slug : null;
}

/** The parts of landing_page()'s answer the preview reads. */
interface LandingRow {
  /** The languages the page is complete in and staff have opened (S1-E18-21). */
  languages?: string[];
  content: {
    theme?: string;
    blocks?: LandingBlockForWords[];
    /** The search fields (S1-E11-38), in each of the page's languages. */
    search?: { hidden?: boolean } & Partial<
      Record<LandingLanguage, { title?: string; description?: string }>
    >;
  };
}

/**
 * Turns landing_page()'s answer into the preview: the hero's title and introduction in the wanted
 * language (Romanian by default), and the theme's colour (plum when the theme isn't one of the
 * pictures).
 *
 * @param row - the page as the database answered it
 * @param language - which of the page's languages to read ("ro" when left out)
 * @returns the preview, or null when the page has no hero title
 */
export function landingPreviewFrom(
  row: LandingRow,
  language: LandingLanguage = 'ro',
): LandingPreview | null {
  // Step 1: the words: staff's search fields win, an empty one keeps the hero's (S1-E11-38;
  // src/lib/searchWords.ts, shared with Staff › Website › Search and sharing).
  const ownWords = landingPageWords({ blocks: row.content.blocks }, language);
  if (ownWords.title === '') return null;
  const words = landingPageWords(row.content, language);
  // Step 2: the hero's own words for the first HTML: the same title, and its introduction in full.
  const hero = landingBlocksOf(row.content.blocks).find((block) => block.kind === 'hero');
  const intros = [hero?.[language], hero?.en, hero?.ro].map((heroWords) =>
    textOf(heroWords?.intro),
  );
  const intro = intros.find((text) => text !== '') ?? '';
  // Step 3: the other blocks' text, and the theme's colour, plum when the theme isn't one of the pictures.
  return {
    title: words.title,
    description: words.description,
    colour: landingPreviewColour(row.content.theme),
    isHidden: words.isHidden,
    languages: row.languages,
    visible: {
      heading: ownWords.title,
      intro,
      parts: landingTextParts(row.content.blocks, language),
    },
  };
}

/**
 * The language an address asks for: the one in front ("/ro/c/<name>", "/sv/c/<name>"), or English
 * for a plain address (LANG-1). Whether the page has it is landingLanguageShown()'s answer.
 *
 * @param pathname - the request's path
 * @returns the language
 */
export function landingLanguageOf(pathname: string): LandingLanguage {
  return interfaceLanguageOf(pageLanguageOf(pathname));
}

/**
 * The address search engines should list for a landing page: the one of the language it is shown
 * in, "/ro/c/<name>" for the Romanian words and the plain address for the English ones (LANG-1). An
 * address whose language the page doesn't have yet shows the English words, so it names the plain
 * one (S1-E18-02).
 *
 * @param url - the request's address
 * @param language - the language the page is shown in
 * @returns the canonical address, without any query (no tracking codes, S1-E4-05)
 */
export function landingCanonicalOf(url: URL, language: LandingLanguage): string {
  const place = { ...fallbackPlace, language };
  const ownPath = pathWithoutPlace(url.pathname.replace(/\/+$/, ''));
  return `${url.origin}${pathAtPlace(place, ownPath)}`;
}

/**
 * The page's words as HTML for the app's root, where they show until the app starts and replaces
 * them with the same words (as the website pages do, GROWTH-1). Never hidden text; every word is
 * escaped.
 *
 * @param preview - the page's preview
 * @param language - the language of its words, which its links keep (S1-E5-37)
 * @returns the HTML, or an empty text when there are no words
 */
export function landingVisibleHtml(preview: LandingPreview, language: LandingLanguage): string {
  if (preview.visible === undefined || preview.visible.heading === '') return '';
  const intro = preview.visible.intro === '' ? '' : `<p>${escapeHtml(preview.visible.intro)}</p>`;
  const rest = landingPartsHtml(preview.visible.parts ?? [], language);
  return `<main><h1>${escapeHtml(preview.visible.heading)}</h1>${intro}${rest}</main>`;
}

/**
 * The link preview picture's colour for a landing page's theme.
 *
 * @param theme - the page's theme, as stored
 * @returns one of the colours in public/link-previews/, plum when the theme isn't one of them
 */
export function landingPreviewColour(theme: string | undefined): string {
  const wanted = theme ?? '';
  return Object.keys(linkPreviewPalette).includes(wanted) ? wanted : 'plum';
}

/**
 * Puts the site's name into a landing page's preview where staff wrote "{{productName}}" (the
 * name is a setting, never typed into page text; CLAUDE.md, names and domains). The site's name
 * comes from index.html's title, which the build fills from src/config/brand.ts.
 * ABOUT-3: the About us page's search title and description name the product.
 *
 * @param preview - the page's preview
 * @param siteName - the site's name
 * @returns the preview with the name filled in
 */
export function landingPreviewWithSiteName(
  preview: LandingPreview,
  siteName: string,
): LandingPreview {
  const named = (text: string) => text.replaceAll('{{productName}}', siteName);
  const visible =
    preview.visible === undefined
      ? undefined
      : {
          heading: named(preview.visible.heading),
          intro: named(preview.visible.intro),
          // Any other token only the live page knows is left out, as on the home page.
          parts: preview.visible.parts?.map((part) => ({
            ...part,
            text: withoutTokens(part.text, siteName),
          })),
        };
  return {
    ...preview,
    title: named(preview.title),
    description: named(preview.description),
    visible,
  };
}

/**
 * Asks the database for a landing page's preview.
 *
 * @param settings - the Supabase address and public anon key
 * @param slug - the page's name
 * @param language - the language the address asks for
 * @returns the preview, in English while the page isn't complete in that language, or null when
 *   there is no live page
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchLandingPreview(
  settings: DatabaseSettings,
  slug: string,
  language: LandingLanguage = 'ro',
): Promise<LandingPreview | null> {
  // Step 1: ask for the drawn card at the same time, so the page waits for one trip (SPEED-2). It
  // never rejects: without a card the colour square stays.
  const drawnCard = landingLinkCardOrNull(settings, slug, language);
  // Step 2: call the public read through Supabase's REST endpoint, as a visitor (the anon key).
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/rpc/landing_page`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(landingPageArguments(slug, language)),
  });
  if (!response.ok) throw new Error(`landing_page answered ${response.status}`);
  // Step 3: no page, or a page without a title, has no preview.
  const row = (await response.json()) as LandingRow | null;
  if (row === null) return null;
  const shownLanguage = landingLanguageShown(row.languages, language);
  const preview = landingPreviewFrom(row, shownLanguage);
  // Step 4 (NEWLOOK-13b): the drawn card joins a live page's preview.
  if (preview === null) return null;
  preview.card = await drawnCard;
  await fillClassicsCountIn(preview, settings, shownLanguage);
  return preview;
}

/**
 * Writes the number of classics into the page's text, as the page itself does. The number is read
 * only when the text asks for it, so other pages don't wait for a second trip.
 *
 * @param preview - the page's preview; its text is changed in place
 * @param settings - the Supabase address and public anon key
 * @param language - the page's language, for the number's own form
 */
async function fillClassicsCountIn(
  preview: LandingPreview,
  settings: DatabaseSettings,
  language: LandingLanguage,
): Promise<void> {
  const visible = preview.visible;
  if (visible === undefined) return;
  const texts = [visible.intro, ...(visible.parts ?? []).map((part) => part.text)];
  if (!texts.some((text) => text.includes(classicsCountToken))) return;
  const count = await fetchClassicsCount(settings);
  const filled = (text: string) => fillClassicsCount(text, count, language);
  preview.visible = {
    heading: visible.heading,
    intro: filled(visible.intro),
    parts: visible.parts?.map((part) => ({ ...part, text: filled(part.text) })),
  };
}

/**
 * Asks the database for a landing page's drawn card in one language (NEWLOOK-13b).
 *
 * @param settings - the Supabase address and public anon key
 * @param slug - the page's name
 * @param language - the language the address reads the page in
 * @returns the card, or null while none is drawn or when the database can't answer (the preview
 *   then keeps the colour square: the card is a nicety)
 */
export async function landingLinkCardOrNull(
  settings: DatabaseSettings,
  slug: string,
  language: LandingLanguage,
): Promise<LinkCard | null> {
  try {
    const response = await readForPage(
      settings,
      `${settings.supabaseUrl}/rest/v1/rpc/landing_link_card`,
      {
        method: 'POST',
        headers: {
          apikey: settings.anonKey,
          Authorization: `Bearer ${settings.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ page_slug: slug, wanted_language: language }),
      },
    );
    if (!response.ok) throw new Error(`landing_link_card answered ${response.status}`);
    const card = (await response.json()) as { path: string; alt: string } | null;
    return linkCardFrom(settings.supabaseUrl, card);
  } catch {
    console.warn('Landing preview: the link card could not be read; the colour square stays.');
    return null;
  }
}

/**
 * The preview's picture tags: the drawn card when there is one (NEWLOOK-13b), otherwise the plain
 * square in the page's theme colour, whose alt text names the page it stands for (S1-E11-39).
 *
 * @param preview - the page's preview
 * @param origin - the site's origin
 * @returns the og:image and twitter:card tags
 */
export function landingPictureTags(preview: LandingPreview, origin: string): string[] {
  if (preview.card !== null && preview.card !== undefined) return linkCardTags(preview.card);
  const image = `${origin}/link-previews/${preview.colour}.png`;
  return [
    `<meta property="og:image" content="${escapeHtml(image)}">`,
    `<meta property="og:image:width" content="${PREVIEW_IMAGE_SIDE}">`,
    `<meta property="og:image:height" content="${PREVIEW_IMAGE_SIDE}">`,
    `<meta property="og:image:alt" content="${escapeHtml(preview.title)}">`,
    `<meta name="twitter:card" content="summary">`,
  ];
}

/**
 * The links to the page in each of its languages, for search engines (S1-E11-92, S1-E18-21): the
 * same rule as every other page of the site (server/app-page-language.ts).
 *
 * @param languages - the languages the page can be read in
 * @param url - the page's canonical address
 * @param origin - the site's origin
 * @returns one link per language and x-default, the English page
 */
function landingAlternateTags(languages: string[], url: string, origin: string): string[] {
  const ownPath = pathWithoutPlace(new URL(url).pathname);
  return appPageAlternates(origin, ownPath, languages.filter(isInterfaceLanguage)).map(
    (alternate) =>
      `<link rel="alternate" hreflang="${alternate.hreflang}" href="${escapeHtml(alternate.url)}">`,
  );
}

/**
 * Everything the preview adds to the page's <head>.
 *
 * @param preview - the page's preview
 * @param page - the page's address, the site's name and the site's origin
 * @returns the tags as one HTML text
 */
export function landingHeadTags(
  preview: LandingPreview,
  page: { url: string; siteName: string; origin: string },
): string {
  const tags = [
    `<link rel="canonical" href="${escapeHtml(page.url)}">`,
    ...landingAlternateTags(preview.languages ?? ['en', 'ro'], page.url, page.origin),
    `<meta property="og:type" content="website">`,
    `<meta property="og:site_name" content="${escapeHtml(page.siteName)}">`,
    `<meta property="og:title" content="${escapeHtml(preview.title)}">`,
    `<meta property="og:url" content="${escapeHtml(page.url)}">`,
    ...landingPictureTags(preview, page.origin),
    `<meta name="twitter:title" content="${escapeHtml(preview.title)}">`,
  ];
  // The description only when the hero has an introduction.
  if (preview.description !== '') {
    const description = escapeHtml(preview.description);
    tags.push(
      `<meta name="description" content="${description}">`,
      `<meta property="og:description" content="${description}">`,
      `<meta name="twitter:description" content="${description}">`,
    );
  }
  // S1-E11-38: a page staff hid from search engines says so (the header says it too).
  if (preview.isHidden) tags.push('<meta name="robots" content="noindex">');
  return tags.join('\n    ');
}

/**
 * Sends the visitor of a resting page to the home page in the same language (S1-E20-19).
 *
 * @param url - the address the visitor opened
 * @returns the forward, or null for any other page
 */
function restingPageForward(url: URL): Response | null {
  if (!isRestingPagePath(url.pathname)) return null;
  // For now, not for good (302): the page comes back at the same address, and browsers keep a 301.
  const location = `${homePathFor(url.pathname)}${url.search}`;
  return new Response(null, { status: 302, headers: { Location: location } });
}

/**
 * Answers a request for /c/<name> with the app's page and its preview.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the preview
 * @returns the page with the preview tags, noindex when there is no live page, unchanged when the
 *   database can't be reached, and a forward to the home page while the page rests
 */
export async function handleLandingLink(
  request: Request,
  host: LandingLinkHost,
): Promise<Response> {
  const url = new URL(request.url);
  const forward = restingPageForward(url);
  if (forward !== null) return forward;
  // Step 1: the page itself; anything but a landing page address goes out as it is.
  const page = await host.fetchIndexHtml();
  const slug = parseLandingAddress(url.pathname);
  if (slug === null || !page.ok) return page;
  // SEO-FIX-1: the language the address asks for.
  const wantedLanguage = landingLanguageOf(url.pathname);
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the preview; when the database can't be reached, the page still loads, unchanged.
  let preview: LandingPreview | null;
  try {
    preview = await host.findPreview(slug, wantedLanguage);
  } catch {
    console.warn(
      'Landing preview: the database could not be reached; the page went out without tags.',
    );
    return standInPage(html, page.status, headers);
  }
  // Step 3: no live page: no preview, a 404 and not indexable (S1-E1-13).
  if (preview === null) {
    return missingPageAnswer(html, headers);
  }
  // Step 4: the site's name in place of "{{productName}}" (ABOUT-3: the About us page's search
  // title names the product), then the tags; the canonical address carries no query (no tracking
  // codes, S1-E4-05) and, for an older address, names the page with its place (SEO-FIX-1).
  preview = landingPreviewWithSiteName(preview, siteNameOf(html));
  // S1-E18-21: the language the words are really in: English while the page isn't complete.
  const language = landingLanguageShown(preview.languages, wantedLanguage);
  if (preview.isHidden) headers.set('X-Robots-Tag', 'noindex');
  const tags = landingHeadTags(preview, {
    url: landingCanonicalOf(url, language),
    siteName: siteNameOf(html),
    origin: url.origin,
  });
  // Step 5: the page's language and the hero's words as real text in the first HTML (SEO-FIX-1).
  const withLanguage = html.replace(/<html lang="[^"]*">/, `<html lang="${language}">`);
  // SEO-FIX-4: the site's name after the title when it fits in 60 characters (src/lib/searchTitle.ts).
  const searchTitle = fitSearchTitle(preview.title, [], siteNameOf(html));
  const withTags = injectIntoHead(withLanguage, searchTitle, tags);
  const withWords = injectIntoRoot(withTags, landingVisibleHtml(preview, language));
  return new Response(withWords, { status: page.status, headers });
}
