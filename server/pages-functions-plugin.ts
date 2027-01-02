/**
 * Serves our Cloudflare Pages Functions from Vite's own servers, so `npm run dev`,
 * `npm run preview` and the end-to-end tests behave like Cloudflare (story S1-E2-01).
 *
 * Who uses it: vite.config.ts. It never runs in production: Cloudflare runs functions/ itself.
 * Routes: POST /api/password-check (server/password-check.ts), GET /api/signup-context
 * (server/signup-context.ts, S1-E2-10), POST /api/contact (server/contact.ts, S1-E14-04),
 * POST /api/decision-emails (server/decision-emails.ts, S1-E10-04),
 * POST /api/notification-emails and POST /api/unsubscribe (server/notification-emails.ts,
 * S1-E7-02: the worker key is EMAIL_WORKER_KEY, the seeded Vault value; emails go to Mailpit),
 * POST /api/notice (server/notice.ts, S1-E10-02: signed with NOTICE_SECRET, the same value the
 * tests put in the local Vault; its emails go to Mailpit too) and
 * POST /api/picture-check (server/picture-check.ts, S1-E10-05: always the stub locally, signed
 * with PICTURE_CHECK_SECRET, the same value the tests put in the local Vault),
 * POST and DELETE /api/abuse-image (server/abuse-image.ts, S1-E10-18, S1-E10-27: signed with SIGNUP_CONTEXT_SECRET),
 * GET /api/picture-preview/… (server/picture-preview.ts, IDEAS-2f: a shared picture's preview),
 * POST /api/embed (server/embeds.ts, S1-E3-10: always the oEmbed stand-in locally, so nothing
 * leaves the machine),
 * /api/canva/… (server/canva.ts, S1-E3-12: always the Canva stand-in locally, with its own token
 * key),
 * /age-check/app-return (server/age-check/app-return.ts, S1-E16-21),
 * /sign-in/app-return (server/app-return/sign-in-return.ts, S1-E16-12),
 * /api/age-check/… (server/age-check.ts, S1-E2-08: always the Yoti stand-in locally, signed with
 * AGE_CHECK_SECRET, the same value the tests put in the local Vault),
 * /api/parent-consent/… (server/parent-consent.ts, S1-E2-03: signed with PARENTAL_CONSENT_SECRET,
 * the same value the tests put in the local Vault; the emails go to Mailpit),
 * /api/account-copy/picture (server/account-copy-picture.ts, S1-E13-10: the local Supabase),
 * /api/data-request-parent/… (server/data-request-parent.ts, ADMIN-2c3: the same secret and Mailpit),
 * POST /api/delete-account-now (server/delete-account-now.ts, S1-E13-16: the email goes to Mailpit),
 * POST /api/translate-case (server/translate-case.ts, S1-E18-04: always the stand-in translator locally),
 * POST /api/word-meaning (server/word-meaning.ts, S1-E4-18a: the same word files as the site),
 * /api/age-proof/… (server/age-proof.ts, DIDIT-1b: the parent or guardian link, signed with
 * AGE_CHECK_SECRET; the email goes to Mailpit),
 * /api/teacher-check/… (server/teacher-check.ts, S1-E2-11: signed with TEACHER_CHECK_SECRET, the
 * same value the tests put in the local Vault; the link goes to Mailpit) and
 * POST /api/waitlist-alerts (server/waitlist-alerts.ts, WAITLIST-2: one staff email for each new
 * person on the waiting list, with the notification worker's key; the emails go to Mailpit),
 * POST /api/confirm-reminders (server/confirm-reminders.ts, CONFIRM-1: the one "confirm your
 * email" reminder, with the same worker key; local Auth sends it to Mailpit),
 * POST /api/age-check-emails (server/age-check-emails.ts, S1-E2-31: the emails before an account is
 * deleted for a missing age check, with the same worker key; the emails go to Mailpit),
 * GET /s/… (server/link-preview.ts, S1-E4-04: the shared link's Open Graph tags, read from the
 * local Supabase with VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, as on Cloudflare).
 * GET /c/… (server/landing-preview.ts, S1-E11-14: a landing page's Open Graph tags, the same way).
 * GET /u/… (server/profile-head.ts, GROWTH-3: a profile's search and share tags, the same way).
 * GET /spaces/<slug>… and /forums/space-<slug>/… (server/space-head.ts, GROWTH-4: noindex unless
 *   the space is fully public).
 * GET /forums/<slug>[/<number>] (server/forum-head.ts, S1-E18-40: a staff forum's or thread's tags).
 * GET /discover and GET /forums (server/app-page-head.ts, SEO-FIX-2: the two pages' search and share
 *   tags, from the locale files).
 * GET /discover/all/<list> (server/shelf-list-head.ts, S1-E5-35).
 * GET /discover/c/<slug>, /discover/t/<tag>, /discover/g/<genre>, /discover/m/<mood> and a saved
 *   search, /discover/<a>/<b>[/<c>] (server/list-page-head.ts, SEO-FIX-5, SEO-FIX-6, MOODS-3 and
 *   SAVED-1: a list's search tags and first HTML, made from the database).
 * GET /contact (server/app-page-head.ts, SEO-FIX-5) and GET /legal/<document>
 *   (server/legal-head.ts, SEO-FIX-5).
 * GET / and GET /help/… (server/website-head.ts, S1-E11-37: the home page's and help pages' search
 * and share tags, the same way; the country is LOCAL_FAKE_COUNTRY or the X-Fake-Country header).
 * GET /sitemap.xml and GET /robots.txt (server/sitemap.ts, S1-E11-38), from the local Supabase.
 * GET /search, /series/<slug>, /authors/<slug> (S1-E5-17), /character-names and /character-last-names and under them (S1-E3-28, S1-E3-34), /prompts and under it (S1-E11-129) and /s/<story>/atlas/<area>[/<entry>] (server/search-page-head.ts,
 *   server/series-head.ts and server/sample-atlas-head.ts, FOOTER-SEO-1: their titles and
 *   descriptions, the series and plans read from the local Supabase).
 * Stand-ins:
 * - with PASSWORD_CHECK_STUB=1 (set by playwright.config.ts) the leaked-password check answers
 *   from a fixed list instead of the internet, so tests don't depend on an outside service: the
 *   one leaked password is "Password1234";
 * - there is no Cloudflare locally, so the country is LOCAL_FAKE_COUNTRY (Romania when unset; any
 *   other value, for example "XX" for unknown, to try another country; end-to-end tests send an
 *   X-Fake-Country header instead) and the token is signed
 *   with SIGNUP_CONTEXT_SECRET from the environment (none: no token, as on a site without it);
 * - the Contact us form's emails go into Mailpit, the local Supabase's mail catcher
 *   (http://127.0.0.1:54324), instead of Brevo, so they can be read locally and by the tests.
 */
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import type { IncomingMessage, ServerResponse } from 'node:http';
import { resolve } from 'node:path';

import { loadEnv, type Connect, type Plugin } from 'vite';

import { brandDefaults, readBrand, type BrandEnvironment } from '../src/config/brand.ts';

import { appReturnPage } from './age-check/app-return.ts';
import { signInReturnPage } from './app-return/sign-in-return.ts';
import { handleAgeCheck } from './age-check.ts';
import { handleAgeProof } from './age-proof.ts';
import { handleCanva } from './canva.ts';
import { handleContact, sendWithMailpit } from './contact.ts';
import { handleAccountCopyPicture } from './account-copy-picture.ts';
import { handleDataRequestParent } from './data-request-parent.ts';
import { handleDecisionEmails } from './decision-emails.ts';
import { standInTranslator } from './case-translator.ts';
import { handleTranslateCase } from './translate-case.ts';
import { handleDeleteAccountNow } from './delete-account-now.ts';
import { handleEmbed } from './embeds.ts';
import { oembedLookup } from './embeds/oembed.ts';
import { fetchLandingPreview, handleLandingLink, parseLandingAddress } from './landing-preview.ts';
import { fetchProfileHead, handleProfilePage, parseProfileAddress } from './profile-head.ts';
import { handleAppPage, parseAppPageAddress } from './app-page-head.ts';
import { fetchOpenLanguages } from './open-languages.ts';
import { askedPreviewLanguage } from './preview-language.ts';
import { withPageSearchOverride } from './page-search-override.ts';
import { fetchListPageHead, handleListPage, parseListPageAddress } from './list-page-head.ts';
import { handleShelfList, parseShelfListAddress } from './shelf-list-head.ts';
import {
  fetchSampleAtlasHead,
  handleSampleAtlasPage,
  parseSampleAtlasAddress,
} from './sample-atlas-head.ts';
import { fetchForumHead, handleForumPage, parseForumAddress } from './forum-head.ts';
import { handleSearchPage, isSearchPageAddress } from './search-page-head.ts';
import { fetchAuthorHead, handleAuthorPage, parseAuthorAddress } from './author-head.ts';
import { fetchNamesHead, handleNamesPage, parseNamesAddress } from './names-head.ts';
import { fetchPromptsHead, handlePromptsPage, parsePromptsAddress } from './prompts-head.ts';
import { fetchSeriesHead, handleSeriesPage, parseSeriesAddress } from './series-head.ts';
import { fetchLegalHead, handleLegalPage, parseLegalAddress } from './legal-head.ts';
import { fetchBookContents } from './book-contents-html.ts';
import { fetchStoryMoreLinks } from './story-more-links.ts';
import { fetchChapterBody } from './chapter-text-html.ts';
import { fetchSpaceHead, handleSpacePage, parseSpaceAddress } from './space-head.ts';
import { handleJoinPage, joinHeadHostFor, parseJoinAddress } from './join-head.ts';
import {
  fetchLinkPreview,
  handleSharedLink,
  parseSharedAddress,
  type DatabaseSettings,
} from './link-preview.ts';
import { databaseSitemapHost, handleSitemapFiles, sitemapPageFrom } from './sitemap.ts';
import { databaseLlmsHost, handleLlmsTxt } from './llms-txt.ts';
import {
  fetchWebsiteHead,
  fetchWebsiteMarkets,
  handleWebsitePage,
  parseWebsiteAddress,
} from './website-head.ts';
import { movedPageForward } from './guide-forwards.ts';
import { handlePicturePreview } from './picture-preview.ts';
import { handleNotice } from './notice.ts';
import { handleWaitlistAlerts } from './waitlist-alerts.ts';
import { handleWordMeaning } from './word-meaning.ts';
import { handleConfirmReminders } from './confirm-reminders.ts';
import { handleAgeCheckEmails } from './age-check-emails.ts';
import {
  handleNotificationEmails,
  handleUnsubscribe,
  type NotificationEmailOptions,
} from './notification-emails.ts';
import { handleParentConsent } from './parent-consent.ts';
import { handleTeacherCheck } from './teacher-check.ts';
import { handleAbuseImage } from './abuse-image.ts';
import { handleAbuseImageFile } from './abuse-image-file.ts';
import { handlePictureCheck } from './picture-check.ts';
import { pictureChecker } from './picture-check/index.ts';
import { overridesFromDatabase } from './send-email.ts';
import { handleSupportEmails, handleSupportInbound } from './support-emails.ts';
import { handleSignupContext } from './signup-context.ts';
import { startDataFor, type StartDataRun } from './start-data.ts';
import { makeSignupIpToken } from './signup-ip.ts';
import {
  fetchFromHaveIBeenPwned,
  handlePasswordCheck,
  type FetchPasswordRange,
} from './password-check.ts';

/** The password the stand-in reports as leaked. */
export const stubLeakedPassword = 'Password1234';

/**
 * The stand-in range service: lists the leaked password's hash under its prefix, with padding.
 *
 * @param prefix - 5 hexadecimal characters
 * @returns a range list in the service's format
 */
const fetchFromStub: FetchPasswordRange = async (prefix) => {
  const leakedHash = createHash('sha1').update(stubLeakedPassword).digest('hex').toUpperCase();
  const lines = ['0000000000000000000000000000000000A:0'];
  if (leakedHash.startsWith(prefix)) lines.push(`${leakedHash.slice(5)}:42`);
  return new Response(lines.join('\r\n'));
};

/**
 * Turns Node's request into a web Request, as Cloudflare hands one to a function.
 *
 * @param nodeRequest - the dev server's request
 * @returns the same request as a web Request
 */
async function toWebRequest(nodeRequest: IncomingMessage): Promise<Request> {
  const chunks: Buffer[] = [];
  for await (const chunk of nodeRequest) chunks.push(chunk as Buffer);
  return new Request(`http://localhost${nodeRequest.url ?? '/'}`, {
    method: nodeRequest.method,
    headers: nodeRequest.headers as Record<string, string>,
    body: nodeRequest.method === 'GET' ? undefined : Buffer.concat(chunks),
  });
}

/**
 * Sends a web Response back through Node's response.
 *
 * @param response - what the function answered
 * @param nodeResponse - the dev server's response
 */
async function sendWebResponse(response: Response, nodeResponse: ServerResponse): Promise<void> {
  nodeResponse.statusCode = response.status;
  response.headers.forEach((value, name) => nodeResponse.setHeader(name, value));
  // The bytes as they are, because a picture (the Canva export, S1-E3-12) must not pass through
  // text, and as they come, because a page's last lines follow later (start-data.ts, SPEED-2).
  if (response.body !== null) {
    for await (const part of response.body) nodeResponse.write(part);
  }
  nodeResponse.end();
}

/** How each server reads the app's index.html: the dev server builds it, preview reads dist/. */
type ReadIndexHtml = (url: string) => Promise<string>;

/**
 * The answers that come before any page's head, as on Cloudflare: the map of the site for AI tools
 * at /llms.txt (GEO-1, server/llms-txt.ts, functions/llms.txt.ts) and the 301 from a help page that
 * became a writing guide (GUIDES-6).
 *
 * @param request - the request
 * @param settings - the local Supabase's address and anon key
 * @param fetchIndexHtml - how this server reads index.html
 * @returns the answer, or null when the request is for anything else
 */
function earlyAnswer(
  request: Request,
  settings: { supabaseUrl: string; anonKey: string },
  fetchIndexHtml: () => Promise<Response>,
): Promise<Response> | null {
  if (new URL(request.url).pathname === '/llms.txt') {
    return handleLlmsTxt(request, databaseLlmsHost(settings, fetchIndexHtml));
  }
  const forward = movedPageForward(request);
  return forward === null ? null : Promise.resolve(forward);
}

/**
 * startDataFor() with the local settings: the first screen's answers for one page (SPEED-2).
 *
 * @param request - the page's request (tests may name a country and a region in its headers)
 * @param environment - the local Supabase address and public key
 * @returns the same as startDataFor()
 */
function localStartData(request: Request, environment: Record<string, string>): StartDataRun {
  return startDataFor(request, {
    supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
    anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
    cloudflareCountry: localCountryOf(request),
    cloudflareRegionCode: request.headers.get('X-Fake-Region'),
    signingSecret: process.env.SIGNUP_CONTEXT_SECRET,
    scrambleSecret: process.env.IP_SCRAMBLE_SECRET,
  });
}

/**
 * The visitor's country locally: the tests' header, LOCAL_FAKE_COUNTRY, or Romania.
 *
 * @param request - the incoming request
 * @returns the country code Cloudflare would name
 */
function localCountryOf(request: Request): string {
  return request.headers.get('X-Fake-Country') ?? process.env.LOCAL_FAKE_COUNTRY ?? 'RO';
}

/**
 * The handler for a shared story or chapter address, a landing page at /c/<name> (part
 * CONTESTS-13a2c), or the home page or a help page (S1-E11-37), with the local Supabase as the
 * database.
 *
 * @param readIndexHtml - how this server reads index.html
 * @param environment - the VITE_ values (the shell's win over the .env files, as in Vite)
 * @returns the function that answers GET /s/…
 */
function sharedLinkHandler(readIndexHtml: ReadIndexHtml, environment: Record<string, string>) {
  // SEO-META-1: staff's own search words go over every page's automatic ones, as on Cloudflare
  // (server/page-search-override.ts reads only for the addresses that take them). The joining
  // pages' words are English unless the link asks for a language (S1-E18-35), and so are staff's.
  return (request: Request) => {
    const url = new URL(request.url);
    const isJoiningPage = parseJoinAddress(url.pathname) !== null;
    const pageLanguage = isJoiningPage ? (askedPreviewLanguage(url) ?? 'en') : undefined;
    // SPEED-2: the first screen's reads start now and go out with the page, as on Cloudflare.
    const { settings, intoPage } = localStartData(request, environment);
    const answer = pageAnswer(request, settings);
    return intoPage(withPageSearchOverride(request, settings, answer, pageLanguage));
  };

  /**
   * The page's answer from its own head handler, before staff's search words.
   *
   * @param request - the incoming GET request
   * @param settings - the local Supabase, with the page's shared reads
   * @returns the answer
   */
  function pageAnswer(request: Request, settings: DatabaseSettings): Promise<Response> {
    const fetchIndexHtml = async () =>
      new Response(await readIndexHtml(new URL(request.url).pathname), {
        headers: { 'Content-Type': 'text/html' },
      });
    // /llms.txt (GEO-1) and a help page that became a writing guide (GUIDES-6) are answered first.
    const findOpenLanguages = () => fetchOpenLanguages(settings);
    const early = earlyAnswer(request, settings, fetchIndexHtml);
    if (early !== null) return early;
    // The home page, the help pages and the writing guides have search and share tags of their
    // own (S1-E11-37; GUIDES-2).
    if (parseWebsiteAddress(new URL(request.url).pathname) !== null) {
      return handleWebsitePage(request, {
        fetchIndexHtml,
        findHead: (address, place) => fetchWebsiteHead(settings, address, place),
        findMarkets: () => fetchWebsiteMarkets(settings),
        cloudflareCountry: localCountryOf(request),
      });
    }
    // Read, Together and Contact (from the locale files), category and tag pages and legal
    // pages (from the database) have search words of their own (SEO-FIX-2, SEO-FIX-5).
    const appPage = appOrListOrLegalAnswer(request, settings, fetchIndexHtml);
    if (appPage !== null) return appPage;
    // A member's profile at /u/<handle> has search and share tags of its own (GROWTH-3).
    if (parseProfileAddress(new URL(request.url).pathname) !== null) {
      return handleProfilePage(request, {
        fetchIndexHtml,
        findHead: (handle) => fetchProfileHead(settings, handle),
        findOpenLanguages,
      });
    }
    // A staff forum, a public space or a thread in one of them (S1-E18-40, GROWTH-4).
    const forumOrSpace = forumOrSpaceAnswer(request, settings, fetchIndexHtml);
    if (forumOrSpace !== null) return forumOrSpace;
    // The joining and signing-in pages, Search, a series and a story's shared plan in Story
    // Atlas (LINKCARDS-V88; FOOTER-SEO-1, part 2).
    const joinOrPlainPage = joinOrPlainPageAnswer(request, settings, fetchIndexHtml);
    if (joinOrPlainPage !== null) return joinOrPlainPage;
    // A landing page at /c/<name> has a preview of its own (S1-E11-14; CONTESTS-13a2c).
    if (parseLandingAddress(new URL(request.url).pathname) !== null) {
      return handleLandingLink(request, {
        fetchIndexHtml,
        findPreview: (slug, language) => fetchLandingPreview(settings, slug, language),
      });
    }
    return handleSharedLink(request, {
      fetchIndexHtml,
      findPreview: (address, chooseLanguage) => fetchLinkPreview(settings, address, chooseLanguage),
      findOpenLanguages,
      // A classic's chapter text in the first HTML, as on Cloudflare (SEO-FIX-2).
      findChapterBody: (address) => fetchChapterBody(settings, address),
      // A book page's title and contents, with links to a classic's chapters (SEO-FIX-3).
      findBookContents: (storySlug) => fetchBookContents(settings, storySlug),
      // The lists the story belongs to, as links (SEO-PASS-1).
      findMoreLinks: (storySlug, language) => fetchStoryMoreLinks(settings, storySlug, language),
    });
  }
}

/**
 * The answer for Discover, the forums' list or the contact page (server/app-page-head.ts), a
 * named list (server/shelf-list-head.ts), a
 * category or tag page (server/list-page-head.ts), a classic writer's page (server/author-head.ts)
 * or a legal page (server/legal-head.ts), as on
 * Cloudflare (SEO-FIX-2, SEO-FIX-5).
 *
 * @param request - the incoming GET request
 * @param settings - the local Supabase's address and anon key
 * @param fetchIndexHtml - how this server reads index.html
 * @returns the answer, or null for any other address
 */
function appOrListOrLegalAnswer(
  request: Request,
  settings: DatabaseSettings,
  fetchIndexHtml: () => Promise<Response>,
): Promise<Response> | null {
  const pathname = new URL(request.url).pathname;
  // Read fresh each time, so a test can open a language (Cloudflare keeps it ten minutes).
  const findOpenLanguages = () => fetchOpenLanguages(settings);
  // The writing prompts (S1-E11-129).
  if (parsePromptsAddress(pathname) !== null) {
    return handlePromptsPage(request, {
      fetchIndexHtml,
      findHead: (address) => fetchPromptsHead(settings, address),
      findOpenLanguages,
    });
  }
  if (parseAppPageAddress(pathname) !== null) {
    return handleAppPage(request, { fetchIndexHtml, findOpenLanguages });
  }
  // A named list such as /discover/all/classics (S1-E5-35).
  if (parseShelfListAddress(pathname) !== null) {
    return handleShelfList(request, { fetchIndexHtml, findOpenLanguages });
  }
  if (parseListPageAddress(pathname) !== null) {
    return handleListPage(request, {
      fetchIndexHtml,
      findHead: (address) => fetchListPageHead(settings, address),
      findOpenLanguages,
    });
  }
  // The page of a classic writer (S1-E5-17).
  if (parseAuthorAddress(pathname) !== null) {
    return handleAuthorPage(request, {
      fetchIndexHtml,
      findHead: (slug, language) => fetchAuthorHead(settings, slug, language),
      findOpenLanguages,
    });
  }
  // The names for characters (S1-E3-28).
  if (parseNamesAddress(pathname) !== null) {
    return handleNamesPage(request, {
      fetchIndexHtml,
      findHead: (address) => fetchNamesHead(settings, address),
      findOpenLanguages,
    });
  }
  if (parseLegalAddress(pathname) !== null) {
    return handleLegalPage(request, {
      fetchIndexHtml,
      findHead: (slug, language) => fetchLegalHead(settings, slug, language),
      brand: readBrand(process.env as BrandEnvironment),
      findOpenLanguages,
    });
  }
  return null;
}

/**
 * The answer for a staff forum or its thread (server/forum-head.ts) and for a space's page or thread
 * (server/space-head.ts), as on Cloudflare.
 *
 * @param request - the incoming GET request
 * @param settings - the local Supabase's address and anon key
 * @param fetchIndexHtml - how this server reads index.html
 * @returns the answer, or null for any other address
 */
function forumOrSpaceAnswer(
  request: Request,
  settings: DatabaseSettings,
  fetchIndexHtml: () => Promise<Response>,
): Promise<Response> | null {
  const { pathname } = new URL(request.url);
  // The languages a link may ask its preview for (S1-E18-35), read fresh so a test can open one.
  const findOpenLanguages = () => fetchOpenLanguages(settings);
  // A staff forum or a thread in it has a name, line and picture of its own (S1-E18-40).
  if (parseForumAddress(pathname) !== null) {
    return handleForumPage(request, {
      fetchIndexHtml,
      findHead: (address, language) => fetchForumHead(settings, address, language),
      findOpenLanguages,
    });
  }
  // A space's page or thread says noindex unless the space is fully public (GROWTH-4).
  if (parseSpaceAddress(pathname) !== null) {
    return handleSpacePage(request, {
      fetchIndexHtml,
      findHead: (spaceSlug, threadNumber) => fetchSpaceHead(settings, spaceSlug, threadNumber),
      findOpenLanguages,
    });
  }
  return null;
}

/**
 * The answer for the joining and signing-in pages (server/join-head.ts), Search
 * (server/search-page-head.ts), a series (server/series-head.ts) or a story's shared plan in
 * Story Atlas (server/sample-atlas-head.ts), as on Cloudflare (LINKCARDS-V88; FOOTER-SEO-1,
 * part 2). Kept apart from pageAnswer so each stays short.
 *
 * @param request - the incoming GET request
 * @param settings - the local Supabase's address and anon key
 * @param fetchIndexHtml - how this server reads index.html
 * @returns the answer, or null for any other address
 */
function joinOrPlainPageAnswer(
  request: Request,
  settings: DatabaseSettings,
  fetchIndexHtml: () => Promise<Response>,
): Promise<Response> | null {
  const pathname = new URL(request.url).pathname;
  // The languages a link may ask its preview for (S1-E18-35), read fresh so a test can open one.
  const findOpenLanguages = () => fetchOpenLanguages(settings);
  // The sign-up page and invite links show the join and invitation cards (NEWLOOK-13b); they,
  // the log-in page and the staff sign-in page get their titles and descriptions
  // (LINKCARDS-V88).
  if (parseJoinAddress(pathname) !== null) {
    const host = joinHeadHostFor(settings, fetchIndexHtml);
    return handleJoinPage(request, { ...host, findOpenLanguages });
  }
  // Search, a series and a story's shared plan in Story Atlas (FOOTER-SEO-1, part 2).
  if (isSearchPageAddress(pathname)) {
    return handleSearchPage(request, { fetchIndexHtml, findOpenLanguages });
  }
  if (parseSeriesAddress(pathname) !== null) {
    return handleSeriesPage(request, {
      fetchIndexHtml,
      findHead: (seriesSlug) => fetchSeriesHead(settings, seriesSlug),
      findOpenLanguages,
    });
  }
  if (parseSampleAtlasAddress(pathname) !== null) {
    return handleSampleAtlasPage(request, {
      fetchIndexHtml,
      findHead: (storySlug) => fetchSampleAtlasHead(settings, storySlug),
    });
  }
  return null;
}

/** Every address reader that gives an address a head of its own (isPreviewAddress). */
const previewAddressReaders: readonly ((pathname: string) => unknown)[] = [
  parseSharedAddress,
  parseLandingAddress,
  parseProfileAddress,
  parseSpaceAddress,
  parseForumAddress,
  parseAppPageAddress,
  parseShelfListAddress,
  parseListPageAddress,
  parseLegalAddress,
  parseJoinAddress,
  parseWebsiteAddress,
  // FOOTER-SEO-1: Search, a series and a story's shared plan.
  (pathname: string) => (isSearchPageAddress(pathname) ? pathname : null),
  parseSeriesAddress,
  parseAuthorAddress,
  parseNamesAddress,
  parsePromptsAddress,
  parseSampleAtlasAddress,
  // GEO-1: /llms.txt reads index.html for the site's name, so it shares this handler.
  (pathname: string) => (pathname === '/llms.txt' ? pathname : null),
];

/**
 * Whether an address gets a link preview: a shared story or chapter (S1-E4-04), a landing page
 * (S1-E11-14), or the home page or a help page (S1-E11-37). The query, if any, is ignored as on
 * Cloudflare.
 *
 * @param url - the request's address
 * @returns true for /s/…, /c/<name>, /u/<handle> (GROWTH-3), a space's page or thread (GROWTH-4),
 *   /discover, /forums and /contact (SEO-FIX-2, SEO-FIX-5), /discover/c/<slug>, /discover/t/<tag>, /discover/g/<genre>, /discover/m/<mood>,
 *   a saved search such as /discover/poetry/sad (SAVED-1), /discover/all/<list> (S1-E5-35)
 *   (each also under /ro and every other language, LANG-2, S1-E18-02) and /legal/<document> (SEO-FIX-5), /sign-up and /join/<code> (NEWLOOK-13b), /sign-in and
 *   /staff/sign-in (LINKCARDS-V88), /search, /series/<slug> and /s/<story>/atlas/<area>
 *   (FOOTER-SEO-1), / and /help/<address>, and for the
 *   home and help pages with a language in front ("/ro/help/<address>", LANG-1)
 */
function isPreviewAddress(url: string | undefined): boolean {
  const pathname = (url ?? '').split('?')[0] ?? '';
  return previewAddressReaders.some((read) => read(pathname) !== null);
}

/** A handler that answers one function's address. */
type FunctionHandler = (request: Request) => Promise<Response>;

/**
 * The notification email worker's settings locally: the local Supabase, EMAIL_WORKER_KEY from the
 * environment (the seeded Vault value in the e2e tests), the bundled texts with the local
 * overrides, and Mailpit instead of Brevo.
 *
 * @param environment - the VITE_ values
 * @returns the options for handleNotificationEmails()
 */
function notificationEmailOptions(environment: Record<string, string>): NotificationEmailOptions {
  const supabaseUrl = environment.VITE_SUPABASE_URL ?? '';
  const anonKey = environment.VITE_SUPABASE_ANON_KEY ?? '';
  const productName = process.env.VITE_BRAND_NAME ?? brandDefaults.productName;
  return {
    supabaseUrl,
    anonKey,
    workerKey: process.env.EMAIL_WORKER_KEY,
    sender: {
      name: productName,
      email: process.env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
    },
    productName,
    companyName: process.env.VITE_BRAND_COMPANY_NAME ?? brandDefaults.companyName,
    companySiteUrl: process.env.VITE_BRAND_COMPANY_SITE_URL ?? brandDefaults.companySiteUrl,
    sendEmail: sendWithMailpit('http://127.0.0.1:54324/api/v1'),
    readOverrides: overridesFromDatabase(supabaseUrl, anonKey),
  };
}

/**
 * Picks the handler for the support ticket emails (S1-E11-13, ADMIN-2h2): the worker that sends
 * them and the inbound webhook Brevo calls on Cloudflare.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function supportHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): ((request: Request) => Promise<Response>) | null {
  if (url === '/api/support-emails') {
    // The same worker options as the notification emails: the seeded key, Mailpit.
    return (request) => handleSupportEmails(request, notificationEmailOptions(environment));
  }
  if ((url ?? '').startsWith('/api/support-inbound')) {
    return (request) =>
      handleSupportInbound(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        inboundKey: process.env.SUPPORT_INBOUND_KEY,
        ticketSecret: process.env.SUPPORT_TICKET_SECRET,
      });
  }
  return null;
}

/**
 * Picks the handler for "Sexual image of a minor" (S1-E10-18): the local Supabase and the same
 * secret the sign-up functions use.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function abuseImageHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if (url !== '/api/abuse-image') return null;
  const options = {
    supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
    anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
    secret: process.env.SIGNUP_CONTEXT_SECRET,
  };
  return (request) =>
    request.method === 'DELETE'
      ? handleAbuseImageFile(request, options)
      : handleAbuseImage(request, options);
}

/**
 * The public report form (S1-E10-02): the local Supabase, the local secret, Mailpit.
 *
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers POST /api/notice
 */
function noticeHandler(environment: Record<string, string>): FunctionHandler {
  return (request) =>
    handleNotice(request, {
      supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
      anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
      secret: process.env.NOTICE_SECRET,
      // Counts messages by connection (S1-E10-19); a test sends CF-Connecting-IP itself.
      ipSecret: process.env.IP_SCRAMBLE_SECRET,
      supportEmail: process.env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
      productName: process.env.VITE_BRAND_NAME ?? brandDefaults.productName,
      readOverrides: overridesFromDatabase(
        environment.VITE_SUPABASE_URL,
        environment.VITE_SUPABASE_ANON_KEY,
      ),
      sendEmail: sendWithMailpit('http://127.0.0.1:54324/api/v1'),
    });
}

/**
 * Picks the handler for the functions that read or write the local database.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function databaseHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if (url === '/api/notice') return noticeHandler(environment);
  if (url === '/api/picture-check') {
    // The picture check (S1-E10-05): the local Supabase and the stub, never the real services.
    return (request) =>
      handlePictureCheck(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        secret: process.env.PICTURE_CHECK_SECRET,
        // Unset locally, so no IP address is kept (server/scrambled-ip.ts).
        ipSecret: process.env.IP_SCRAMBLE_SECRET,
        checkPicture: pictureChecker({
          mode: 'stub',
          sightengine: { apiUser: '', apiSecret: '' },
          arachnid: { username: '', password: '' },
        }),
      });
  }
  if (url === '/api/notification-emails') {
    // The notification emails (S1-E7-02): the local Supabase, the seeded worker key, Mailpit.
    return (request) => handleNotificationEmails(request, notificationEmailOptions(environment));
  }
  if ((url ?? '').startsWith('/api/unsubscribe')) {
    // The one-click unsubscribe from an email's header (S1-E7-02).
    return (request) =>
      handleUnsubscribe(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
      });
  }
  if (url === '/api/decision-emails') {
    // The decision emails after a case is decided (S1-E10-04): the local Supabase, Mailpit.
    return (request) =>
      handleDecisionEmails(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        supportEmail: process.env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
        productName: process.env.VITE_BRAND_NAME ?? brandDefaults.productName,
        readOverrides: overridesFromDatabase(
          environment.VITE_SUPABASE_URL,
          environment.VITE_SUPABASE_ANON_KEY,
        ),
        sendEmail: sendWithMailpit('http://127.0.0.1:54324/api/v1'),
      });
  }
  // The support ticket emails (ADMIN-2h2), shared pictures (IDEAS-2f) and the email workers
  // (WAITLIST-2, CONFIRM-1, S1-E2-31) read the database too.
  return (
    abuseImageHandlerFor(url, environment) ??
    picturePreviewHandlerFor(url, environment) ??
    supportHandlerFor(url, environment) ??
    emailWorkerHandlerFor(url, environment)
  );
}

/**
 * The handlers for the email workers that share the notification worker's settings: the waiting
 * list's staff emails (WAITLIST-2), the confirm reminders (CONFIRM-1) and the age check emails
 * (S1-E2-31). They send to Mailpit.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values
 * @returns the function that answers it, or null for every other address
 */
function emailWorkerHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  // The staff email for each new person on the waiting list (WAITLIST-2), with the same options.
  if (url === '/api/waitlist-alerts') {
    return (request) => handleWaitlistAlerts(request, notificationEmailOptions(environment));
  }
  // CONFIRM-1: the reminder worker uses the same database, key and address as the alerts.
  if (url === '/api/confirm-reminders') {
    return (request) => handleConfirmReminders(request, notificationEmailOptions(environment));
  }
  // S1-E2-31: the warnings before an account is deleted for a missing age check.
  if (url === '/api/age-check-emails') {
    return (request) => handleAgeCheckEmails(request, notificationEmailOptions(environment));
  }
  return null;
}

/**
 * The handler for a shared picture's preview file (IDEAS-2f), with the local Supabase.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values
 * @returns the function that answers /api/picture-preview/…, or null for every other address
 */
function picturePreviewHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if (!(url ?? '').startsWith('/api/picture-preview/')) return null;
  return (request) =>
    handlePicturePreview(request, {
      supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
      anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
    });
}

/**
 * The request at this server's real address: toWebRequest() always says "localhost", but the
 * Canva stand-in's pages link back to our own pages, so they need the port too.
 *
 * @param request - the request as toWebRequest() made it
 * @returns the same request at http://<Host header>
 */
function withLocalOrigin(request: Request): Request {
  const address = new URL(request.url);
  const host = request.headers.get('host') ?? 'localhost';
  return new Request(`http://${host}${address.pathname}${address.search}`, request);
}

/**
 * The Canva handler's settings locally: the local Supabase and always the stand-in (S1-E3-12).
 *
 * @param environment - the VITE_ values
 * @returns the options for handleCanva()
 */
function canvaOptions(environment: Record<string, string>) {
  return {
    supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
    anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
    tokenSecret: undefined,
    settings: { mode: 'stub' },
  };
}

/**
 * Picks the handler for the functions that stand in for an outside service locally (oEmbed for
 * music and video, Canva for covers, Yoti for the age check), so nothing leaves the machine, then
 * the ones that email a signed link (signedLinkHandlerFor()).
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function outsideServiceHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if (url === '/api/embed') {
    // Music and video cards (S1-E3-10): the local Supabase and the oEmbed stand-in.
    return (request) =>
      handleEmbed(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        lookUpOembed: oembedLookup('stub'),
      });
  }
  if ((url ?? '').startsWith('/api/canva/')) {
    // Design it in Canva (S1-E3-12): the local Supabase and the stand-in, never Canva itself.
    return (request) => handleCanva(withLocalOrigin(request), canvaOptions(environment));
  }
  if ((url ?? '').startsWith('/api/age-check/')) {
    // The age check (S1-E2-08): the local Supabase, the local secret and always the Yoti stand-in.
    return (request) =>
      handleAgeCheck(withLocalOrigin(request), {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        secret: process.env.AGE_CHECK_SECRET,
        settings: { mode: 'stub' },
      });
  }
  if ((url ?? '').split('?')[0] === '/age-check/app-return') {
    // The page that opens an app again after its age check (S1-E16-21).
    return (request) => Promise.resolve(appReturnPage(request));
  }
  if ((url ?? '').split('?')[0] === '/sign-in/app-return') {
    // The page that opens an app again after Google's or Apple's sign-in (S1-E16-12).
    return (request) => Promise.resolve(signInReturnPage(request));
  }
  // The functions that email a signed link come last.
  return signedLinkHandlerFor(url, environment);
}

/**
 * Picks the handler for the functions that email a signed link (parental consent, a data
 * request's parent path, the Teacher badge's school address): the local secrets the tests put in
 * the local Vault, and Mailpit's inbox instead of Brevo.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function signedLinkHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if ((url ?? '').startsWith('/api/parent-consent/')) {
    // Parental consent (S1-E2-03): the local Supabase, the local secret and Mailpit's inbox.
    return (request) =>
      handleParentConsent(withLocalOrigin(request), {
        ...notificationEmailOptions(environment),
        secret: process.env.PARENTAL_CONSENT_SECRET,
      });
  }
  if ((url ?? '').startsWith('/api/data-request-parent/')) {
    // A data request's parent path (ADMIN-2c3): the same secret as parental consent, and Mailpit.
    return (request) =>
      handleDataRequestParent(withLocalOrigin(request), {
        ...notificationEmailOptions(environment),
        secret: process.env.PARENTAL_CONSENT_SECRET,
      });
  }
  if ((url ?? '').startsWith('/api/age-proof/')) {
    // Proof of age's parent or guardian link (DIDIT-1b): the age check's local secret and Mailpit.
    return (request) =>
      handleAgeProof(withLocalOrigin(request), {
        ...notificationEmailOptions(environment),
        secret: process.env.AGE_CHECK_SECRET,
      });
  }
  if ((url ?? '').startsWith('/api/teacher-check/')) {
    // The Teacher badge's school email link (S1-E2-11): the local secret and Mailpit's inbox.
    return (request) =>
      handleTeacherCheck(withLocalOrigin(request), {
        ...notificationEmailOptions(environment),
        secret: process.env.TEACHER_CHECK_SECRET,
      });
  }
  if (url === '/api/translate-case') {
    // The Translate button of a case page (S1-E18-04): the local Supabase and the stand-in translator.
    return (request) =>
      handleTranslateCase(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
        translate: standInTranslator,
      });
  }
  return leavingHandlerFor(url, environment);
}

/**
 * Picks the handler for the functions of somebody who leaves: Delete now and a banned person's data
 * copy.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers it, or null for every other address
 */
function leavingHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  if (url === '/api/delete-account-now') {
    // Delete now (S1-E13-16): the local Supabase and Mailpit's inbox.
    return (request) =>
      handleDeleteAccountNow(withLocalOrigin(request), notificationEmailOptions(environment));
  }
  if (url === '/api/account-copy/picture') {
    // A picture of a banned person's data copy (S1-E13-10): the local Supabase.
    return (request) =>
      handleAccountCopyPicture(request, {
        supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
        anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
      });
  }
  return null;
}

/**
 * The handler for the sitemap and the robots file (S1-E11-38), from the local Supabase.
 *
 * @param url - the request's address
 * @param environment - the VITE_ values: the local Supabase's address and anon key
 * @returns the function that answers /sitemap.xml, /sitemaps/<page>.xml or /robots.txt, or null for
 *   every other address
 */
function sitemapHandlerFor(
  url: string | undefined,
  environment: Record<string, string>,
): FunctionHandler | null {
  const pathname = (url ?? '').split('?')[0] ?? '';
  const isSitemapFile =
    pathname === '/sitemap.xml' || pathname === '/robots.txt' || sitemapPageFrom(pathname) !== null;
  if (!isSitemapFile) return null;
  const settings = {
    supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
    anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
  };
  return async (request) => {
    const host = databaseSitemapHost(settings);
    host.findOpenLanguages = () => fetchOpenLanguages(settings);
    const answer = await handleSitemapFiles(request, host);
    return answer ?? new Response('', { status: 404 });
  };
}

/**
 * Picks the handler for an address, or none.
 *
 * @param url - the request's address
 * @param sharedLink - the shared-link handler for this server
 * @param environment - the VITE_ values, for the functions that read the database
 * @returns the function that answers it, or null for every other address
 */
function handlerFor(
  url: string | undefined,
  sharedLink: (request: Request) => Promise<Response>,
  environment: Record<string, string>,
): ((request: Request) => Promise<Response>) | null {
  // A shared story or chapter (S1-E4-04); the query, if any, is ignored as on Cloudflare.
  // A shared landing page (S1-E11-14) is answered by the same handler.
  if (isPreviewAddress(url)) return sharedLink;
  // What a word pressed in the reader means (S1-E4-18a), from the site's own word files.
  if (url === '/api/word-meaning') {
    return (request) =>
      handleWordMeaning(request, (name) => readFile(resolve(`public/dictionary/en/${name}.bin`)));
  }
  if (url === '/api/password-check') {
    const fetchRange =
      process.env.PASSWORD_CHECK_STUB === '1' ? fetchFromStub : fetchFromHaveIBeenPwned;
    return (request) => handlePasswordCheck(request, fetchRange);
  }
  if (url === '/api/contact') {
    // The emails land in Mailpit locally; the brand values come from the same variables Cloudflare
    // has, with today's values as the fallback (src/config/brand.ts).
    return (request) =>
      handleContact(request, {
        // Counts messages by connection (S1-E10-19); a test sends CF-Connecting-IP itself.
        ipSecret: process.env.IP_SCRAMBLE_SECRET,
        supportEmail: process.env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
        productName: process.env.VITE_BRAND_NAME ?? brandDefaults.productName,
        // Support tickets (S1-E11-13): the local Supabase and the local secret.
        tickets: {
          supabaseUrl: environment.VITE_SUPABASE_URL ?? '',
          anonKey: environment.VITE_SUPABASE_ANON_KEY ?? '',
          secret: process.env.SUPPORT_TICKET_SECRET,
        },
        readOverrides: overridesFromDatabase(
          environment.VITE_SUPABASE_URL ?? '',
          environment.VITE_SUPABASE_ANON_KEY ?? '',
        ),
        sendEmail: sendWithMailpit('http://127.0.0.1:54324/api/v1'),
      });
  }
  const databaseHandler = databaseHandlerFor(url, environment);
  if (databaseHandler !== null) return databaseHandler;
  const outsideServiceHandler = outsideServiceHandlerFor(url, environment);
  if (outsideServiceHandler !== null) return outsideServiceHandler;
  if (url === '/api/signup-context') {
    // A test can ask for another country with the X-Fake-Country header; this file never runs on
    // Cloudflare, where only the real connection counts.
    // A test can send CF-Connecting-IP itself to stand in for Cloudflare's address (part f2).
    return async (request) => {
      const now = new Date();
      const ipToken = await makeSignupIpToken(request, {
        scrambleSecret: process.env.IP_SCRAMBLE_SECRET,
        signingSecret: process.env.SIGNUP_CONTEXT_SECRET,
        now,
      });
      return handleSignupContext(request, {
        cloudflareCountry:
          request.headers.get('X-Fake-Country') ?? process.env.LOCAL_FAKE_COUNTRY ?? 'RO',
        // A test can stand in for a province or state too (REGION-1); none by default.
        cloudflareRegionCode: request.headers.get('X-Fake-Region'),
        secret: process.env.SIGNUP_CONTEXT_SECRET,
        now,
        ipToken,
      });
    };
  }
  return null;
}

/**
 * The middleware that answers the functions' addresses.
 *
 * @param sharedLink - the shared-link handler for this server
 * @param environment - the VITE_ values, passed on to handlerFor()
 * @returns Connect middleware for Vite's dev and preview servers
 */
function pagesFunctionsMiddleware(
  sharedLink: (request: Request) => Promise<Response>,
  environment: Record<string, string>,
): Connect.NextHandleFunction {
  return (request, response, next) => {
    // Only page loads: a POST to a page address (none exist, but be safe) goes on to Vite.
    if (request.method !== 'GET' && isPreviewAddress(request.url)) return next();
    const handler =
      handlerFor(request.url, sharedLink, environment) ??
      sitemapHandlerFor(request.url, environment);
    if (handler === null) return next();
    void toWebRequest(request)
      .then(handler)
      .then((webResponse) => sendWebResponse(webResponse, response))
      .catch(next);
  };
}

/**
 * The Vite plugin.
 *
 * @returns a plugin that adds the middleware to both the dev and the preview server
 */
export function pagesFunctionsPlugin(): Plugin {
  // The VITE_ values, read when Vite knows its mode: .env files first, the shell's on top.
  let environment: Record<string, string> = {};
  return {
    name: 'pages-functions',
    configResolved: (config) => {
      const fromShell = Object.fromEntries(
        Object.entries(process.env).filter(
          (entry): entry is [string, string] => entry[1] !== undefined,
        ),
      );
      environment = {
        ...loadEnv(config.mode, config.envDir || process.cwd(), 'VITE_'),
        ...fromShell,
      };
    },
    configureServer: (server) => {
      // The dev server builds index.html on the fly, with its own scripts in it.
      const readIndexHtml: ReadIndexHtml = async (url) =>
        server.transformIndexHtml(
          url,
          await readFile(resolve(server.config.root, 'index.html'), 'utf8'),
        );
      server.middlewares.use(
        pagesFunctionsMiddleware(sharedLinkHandler(readIndexHtml, environment), environment),
      );
    },
    configurePreviewServer: (server) => {
      // Preview serves the production build, as Cloudflare does.
      const outDir = resolve(server.config.root, server.config.build.outDir);
      const readIndexHtml: ReadIndexHtml = () => readFile(resolve(outDir, 'index.html'), 'utf8');
      server.middlewares.use(
        pagesFunctionsMiddleware(sharedLinkHandler(readIndexHtml, environment), environment),
      );
    },
  };
}
