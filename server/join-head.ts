/**
 * Search and share words for the joining and signing-in pages: "/sign-up" (the join card),
 * an invite link "/join/<code>" (the invitation card), the log-in page "/sign-in" and the staff
 * sign-in page "/staff/sign-in" (bundle NEWLOOK-13b, board P05; bundle LINKCARDS-V88).
 *
 * Why it exists: people share the sign-up page and invite links in WhatsApp, Messenger and e-mail,
 * and those apps read the page's HTML without running its JavaScript, so without these tags the
 * link shows only the product's name. Search engines read the same first HTML. Robert asked on
 * 12 Dec 2026 (DESIGN V88) for an explicit, descriptive title and a description of 140 characters
 * or fewer on every public page, in og:title, og:description and the twitter tags too. This
 * handler takes the app's index.html and writes into its <head>:
 * - the page's title and description, from src/locales/<language>/pageHeads.json (interface text,
 *   so it lives in the locale files; staff overrides aren't read here);
 * - the drawn link card, from website_link_card() (never a picture of a person, never an offer
 *   line): the join card on "/sign-up", the invitation card on an invite link and the site card on
 *   "/sign-in"; the staff page has no picture;
 * - noindex on an invite link (its code is meant for the people it was sent to) and on the staff
 *   page (it is for the team only), and a canonical link on the two pages search may list.
 * Language (Robert, 12 Dec 2026): previews are in English by default; an invite link is in the
 * language the member who made it uses (their profile's locale, read by invite_link_language()).
 * A link that names an open language ("?lang=sv") is worded in that one first (S1-E18-35).
 * If the database can't be reached, or no card is drawn yet, the page still goes out with its
 * words (English, and the share picture on the log-in page); it always loads.
 * Who calls it: functions/sign-up.ts, functions/join/[[path]].ts, functions/sign-in.ts and
 * functions/staff/sign-in.ts on Cloudflare Pages, and server/pages-functions-plugin.ts locally
 * (npm run dev, npm run preview and the end-to-end tests).
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/website_link_card and
 * /rest/v1/rpc/invite_link_language with the public anon key, and the shared helpers in
 * server/link-preview.ts and server/website-head.ts.
 * Never logged: the request, the code or the visitor (CLAUDE.md rule 12).
 */
import englishPageHeads from '../src/locales/en/pageHeads.json';
import romanianPageHeads from '../src/locales/ro/pageHeads.json';
import englishAuth from '../src/locales/en/auth.json';
import romanianAuth from '../src/locales/ro/auth.json';
import {
  isAppPageLanguage,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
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
import { readForPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';
import { previewLanguageFor, withLanguageInSharedAddress } from './preview-language.ts';
import { pagePicture } from './page-pictures.ts';
import { withMarkedTitle } from './website-head.ts';

/** The pages this file writes a head for. */
export type JoinPage = 'join' | 'invite' | 'signIn' | 'staffSignIn';

/** The languages the page words exist in; the cards are drawn in English and Romanian. */
export type HeadLanguage = AppPageLanguage;

/** The drawn cards these pages show: the join card, the invitation card and the site card. */
export type JoinCardKind = 'join' | 'invite' | 'home_page';

/** A joining page's address, read from the request's path. */
export interface JoinAddress {
  page: JoinPage;
  /** The invite's code on an invite link; null on every other page. */
  inviteCode: string | null;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface JoinHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** A drawn card in one language, or null while none is drawn. */
  findCard: (kind: JoinCardKind, language: HeadLanguage) => Promise<LinkCard | null>;
  /** The language an invite's maker uses, or null when the code is unknown. */
  findInviteLanguage: (inviteCode: string) => Promise<HeadLanguage | null>;
}

/** The words one page's head carries. */
interface PageWords {
  title: string;
  description: string;
}

/** Invite codes as links carry them: letters, digits, "-" and "_" (S1-E11-17). */
const inviteCodePattern = /^[A-Za-z0-9_-]{1,64}$/;

/** Previews are in English unless a page says otherwise (Robert, 12 Dec 2026). */
const DEFAULT_LANGUAGE: HeadLanguage = 'en';

/** Each page's own address, for its canonical link and og:url (which may add the link's language). */
const pagePaths: Record<Exclude<JoinPage, 'invite'>, string> = {
  join: '/sign-up',
  signIn: '/sign-in',
  staffSignIn: '/staff/sign-in',
};

/** The words file each page reads, by page name in pageHeads.json. */
const pageWordKeys: Record<JoinPage, keyof typeof englishPageHeads> = {
  join: 'signUp',
  invite: 'invite',
  signIn: 'signIn',
  staffSignIn: 'staffSignIn',
};

/** The card each page shows; the staff page shows none. */
const pageCards: Record<JoinPage, JoinCardKind | null> = {
  join: 'join',
  invite: 'invite',
  signIn: 'home_page',
  staffSignIn: null,
};

/** Open Graph's name for each language (og:locale). */
const openGraphLocales: Record<HeadLanguage, string> = {
  en: 'en_US',
  ro: 'ro_RO',
  sv: 'sv_SE',
  nb: 'nb_NO',
  da: 'da_DK',
  de: 'de_DE',
  fr: 'fr_FR',
  es: 'es_ES',
  it: 'it_IT',
  pt: 'pt_PT',
};

/**
 * Reads which joining page a path is.
 *
 * @param pathname - the request's path, for example "/sign-up" or "/join/ABC-123"
 * @returns the page, with the invite's code on an invite link, or null for anything else
 */
export function parseJoinAddress(pathname: string): JoinAddress | null {
  // Step 1: a trailing slash is the same page.
  const trimmed = pathname.replace(/\/+$/, '');
  // Step 2: the three fixed addresses.
  if (trimmed === pagePaths.join) return { page: 'join', inviteCode: null };
  if (trimmed === pagePaths.signIn) return { page: 'signIn', inviteCode: null };
  if (trimmed === pagePaths.staffSignIn) return { page: 'staffSignIn', inviteCode: null };
  // Step 3: an invite link, only with a code shaped like the ones the app makes.
  const match = /^\/join\/([^/]+)$/.exec(trimmed);
  const code = match?.[1] ?? '';
  if (!inviteCodePattern.test(code)) return null;
  return { page: 'invite', inviteCode: code };
}

/**
 * Reads a language as one of those the pages exist in.
 *
 * @param value - what the database answered
 * @returns the language, or null for anything else
 */
function headLanguageOf(value: unknown): HeadLanguage | null {
  return typeof value === 'string' && isAppPageLanguage(value) ? value : null;
}

/**
 * Calls one public database function as a visitor (the anon key).
 *
 * @param settings - the Supabase address and public anon key
 * @param name - the function's name
 * @param body - its arguments
 * @returns the function's answer, parsed
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function callPublicFunction(
  settings: DatabaseSettings,
  name: string,
  body: Record<string, unknown>,
): Promise<unknown> {
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${name} answered ${response.status}`);
  return response.json();
}

/**
 * Asks the database for a drawn card.
 *
 * @param settings - the Supabase address and public anon key
 * @param kind - the join card, the invitation card or the site card
 * @param language - the card's language
 * @returns the card, or null while none is drawn
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchJoinCard(
  settings: DatabaseSettings,
  kind: JoinCardKind,
  language: HeadLanguage,
): Promise<LinkCard | null> {
  const card = (await callPublicFunction(settings, 'website_link_card', {
    wanted_kind: kind,
    wanted_key: null,
    wanted_language: language,
  })) as { path: string; alt: string } | null;
  // Only a drawn picture counts.
  return linkCardFrom(settings.supabaseUrl, card);
}

/**
 * Asks the database which language an invite's maker uses (LINKCARDS-V88).
 *
 * @param settings - the Supabase address and public anon key
 * @param inviteCode - the code from the invite link
 * @returns the language, or null when the code is unknown
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchInviteLanguage(
  settings: DatabaseSettings,
  inviteCode: string,
): Promise<HeadLanguage | null> {
  const answer = await callPublicFunction(settings, 'invite_link_language', { code: inviteCode });
  return headLanguageOf(answer);
}

/**
 * The host every caller uses: index.html from the caller, the card and the invite's language from
 * the database's public functions.
 *
 * @param settings - the Supabase address and public anon key
 * @param fetchIndexHtml - how the caller reads the app's index.html
 * @returns the host for handleJoinPage
 */
export function joinHeadHostFor(
  settings: DatabaseSettings,
  fetchIndexHtml: () => Promise<Response>,
): JoinHeadHost {
  return {
    fetchIndexHtml,
    findCard: (kind, language) => fetchJoinCard(settings, kind, language),
    findInviteLanguage: (inviteCode) => fetchInviteLanguage(settings, inviteCode),
  };
}

/**
 * One page's title and description with the site's name filled in.
 *
 * @param page - the joining page
 * @param language - the words' language
 * @param siteName - the site's name from index.html (never written in code: CLAUDE.md)
 * @returns the words
 */
export function joinPageWords(page: JoinPage, language: HeadLanguage, siteName: string): PageWords {
  const heads = pageTextsIn(language, 'pageHeads', {
    en: englishPageHeads,
    ro: romanianPageHeads,
  });
  const words = heads[pageWordKeys[page]];
  const named = (text: string) => text.replaceAll('{{productName}}', siteName);
  return { title: named(words.title), description: named(words.description) };
}

/** What joinHeadTags needs to know about the page. */
export interface JoinHeadInput {
  page: JoinPage;
  language: HeadLanguage;
  card: LinkCard | null;
  siteName: string;
  /** The site's origin, for the canonical link, og:url and the share picture. */
  origin: string;
  /** The request's path without a query, for og:url on an invite link. */
  pathname: string;
}

/**
 * Whether search engines may list a page: an invite's code and the staff page are never listed.
 *
 * @param page - the joining page
 * @returns true for the sign-up and log-in pages
 */
export function isListedPage(page: JoinPage): boolean {
  return page === 'join' || page === 'signIn';
}

/**
 * The picture tags: the drawn card, the general picture on the sign-up and log-in pages while none is
 * drawn, and nothing for an invite's code and the staff page.
 *
 * @param input - the page, its card, the site's name and origin
 * @returns the og:image and twitter:card tags, or a summary twitter card with no picture
 */
function pictureTagsFor(input: JoinHeadInput): string[] {
  if (input.card !== null) return linkCardTags(input.card);
  if (isListedPage(input.page)) return linkCardTags(pagePicture('general', input.language, input));
  return ['<meta name="twitter:card" content="summary">'];
}

/**
 * The tags a joining page gets.
 *
 * @param input - the page, its language, its card, the site's name, origin and path
 * @returns the tags, in the order they go into <head>
 */
export function joinHeadTags(input: JoinHeadInput): string[] {
  // Step 1: the words, the same in the search result and the share card.
  const words = joinPageWords(input.page, input.language, input.siteName);
  const title = escapeHtml(words.title);
  const description = escapeHtml(words.description);
  const listed = isListedPage(input.page);
  const pageUrl = listed
    ? `${input.origin}${pagePaths[input.page as Exclude<JoinPage, 'invite'>]}`
    : `${input.origin}${input.pathname}`;
  const tags = [
    `<meta name="description" content="${description}">`,
    `<meta property="og:type" content="website">`,
    `<meta property="og:site_name" content="${escapeHtml(input.siteName)}">`,
    `<meta property="og:title" content="${title}">`,
    `<meta property="og:description" content="${description}">`,
    `<meta property="og:url" content="${escapeHtml(pageUrl)}">`,
    `<meta property="og:locale" content="${openGraphLocales[input.language]}">`,
    ...pictureTagsFor(input),
    `<meta name="twitter:title" content="${title}">`,
    `<meta name="twitter:description" content="${description}">`,
  ];
  // Step 2: the canonical link on a listed page, noindex on the others.
  if (listed) tags.push(`<link rel="canonical" href="${escapeHtml(pageUrl)}">`);
  else tags.push('<meta name="robots" content="noindex">');
  return tags;
}

/**
 * The language of a page's words and card: the one the link asks for (S1-E18-35), else the invite
 * maker's on an invite link, else English (Robert, 12 Dec 2026).
 *
 * @param url - the request's address
 * @param address - the joining page it names
 * @param host - how to read the invite's language
 * @returns the language; English when the code is unknown or the database can't be reached
 */
async function languageFor(
  url: URL,
  address: JoinAddress,
  host: JoinHeadHost,
): Promise<HeadLanguage> {
  // The staff page has words in English and Romanian only, and nobody shares it.
  if (address.page === 'staffSignIn') return DEFAULT_LANGUAGE;
  const inviteLanguage =
    address.inviteCode === null ? null : await inviteLanguageOf(address.inviteCode, host);
  return previewLanguageFor(url, host, inviteLanguage);
}

/**
 * The language of the member who made an invite.
 *
 * @param inviteCode - the code from the link
 * @param host - how to read it
 * @returns the language; null when the code is unknown or the database can't be reached
 */
async function inviteLanguageOf(
  inviteCode: string,
  host: JoinHeadHost,
): Promise<HeadLanguage | null> {
  try {
    return await host.findInviteLanguage(inviteCode);
  } catch {
    console.warn('Join head: the invite language could not be read; the page is in English.');
    return null;
  }
}

/**
 * The page's card, or null while none is drawn or the database can't be reached.
 *
 * @param page - the joining page
 * @param language - the card's language
 * @param host - how to read the card
 * @returns the card or null
 */
async function cardFor(
  page: JoinPage,
  language: HeadLanguage,
  host: JoinHeadHost,
): Promise<LinkCard | null> {
  const kind = pageCards[page];
  if (kind === null) return null;
  try {
    return await host.findCard(kind, language);
  } catch {
    console.warn('Join head: the link card could not be read; the page went out without it.');
    return null;
  }
}

/**
 * Answers a request for a joining page with the app's page, its words and its card.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html, the card and an invite's language
 * @returns the page with its title and tags; unchanged for any other address; with its words but
 *   no card when the database can't be reached (an invite link and the staff page still say
 *   noindex)
 */
export async function handleJoinPage(request: Request, host: JoinHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a joining address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const address = parseJoinAddress(url.pathname);
  if (address === null || !page.ok) return page;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  if (!isListedPage(address.page)) headers.set('X-Robots-Tag', 'noindex');
  // Step 2: the language, then the card in that language.
  const language = await languageFor(url, address, host);
  const card = await cardFor(address.page, language, host);
  // Step 3: the title (marked, so the app puts the site's name back on the next screen) and tags.
  const siteName = siteNameOf(html);
  const input = { page: address.page, language, card, siteName, origin: url.origin };
  const tags = joinHeadTags({ ...input, pathname: url.pathname.replace(/\/+$/, '') });
  const title = joinPageWords(address.page, language, siteName).title;
  const titled = withMarkedTitle(html, title, siteName);
  // Step 4: the page's own heading and lead line as real text (H1-1), on the listed pages only.
  const headTags = withLanguageInSharedAddress(tags.join('\n    '), url, language);
  const withHead = injectIntoHead(titled, null, headTags);
  return new Response(injectIntoRoot(withHead, joinVisibleHtml(address.page, language)), {
    status: page.status,
    headers,
  });
}

/**
 * The joining page's heading and lead line for the first HTML (H1-1; Robert, 17 Dec 2026: search
 * tools reported pages with no H1). The words are the ones the screen itself shows as its <h1>
 * and the line under it (SignUpPage's JoinHeroWithBubbles, SignInPage's SignInIntro), so a
 * crawler that doesn't run the app reads the same heading people see.
 *
 * @param page - the joining page
 * @param language - the words' language
 * @returns a <main> with an <h1> and a <p>, or an empty text for a page search engines don't list
 *   (an invite link, the staff log-in)
 */
export function joinVisibleHtml(page: JoinPage, language: HeadLanguage): string {
  // Step 1: only the sign-up and log-in pages; the others say noindex anyway.
  if (!isListedPage(page)) return '';
  // Step 2: the screen's own heading lines and lead, in the page's language.
  const auth = pageTextsIn(language, 'auth', {
    en: { signUp: englishAuth.signUp, signIn: englishAuth.signIn },
    ro: { signUp: romanianAuth.signUp, signIn: romanianAuth.signIn },
  });
  const band = page === 'join' ? auth.signUp.band : auth.signIn.band;
  const lines =
    page === 'join'
      ? [band.title1, band.title2, auth.signUp.band.title3]
      : [band.title1, band.title2];
  const heading = lines.filter((line) => line !== '').join(' ');
  return `<main><h1>${escapeHtml(heading)}</h1><p>${escapeHtml(band.lead)}</p></main>`;
}
