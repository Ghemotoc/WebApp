/**
 * Search and share words for the parts of a story's plan its writer shares in Story Atlas, at
 * /s/<story>/atlas/<area> and one entry's page below it (bundle FOOTER-SEO-1, part 2; the SEO
 * thread's copy for a classic's sample Atlas, approved by Robert on 19 Dec 2026).
 *
 * Why it exists: these pages went out as the bare app page, the product's name as their only title
 * and no description. This handler asks get_public_story_plan() what a visitor may see and writes
 * "<title>: characters, places and story map" (shorter when that runs past 60 characters), the
 * description naming the author, a canonical link to the address itself and the heading as real
 * text. A plan a visitor may not see, or an area its writer didn't share, gets noindex, as the
 * screen shows "nothing to see" there.
 * The address under /s/ belongs to the shared-link handler (server/link-preview.ts), but "atlas"
 * can never be a chapter's 8-character code, so functions/s/[[path]].ts sends these addresses
 * here first.
 * Who calls it: functions/s/[[path]].ts on Cloudflare Pages, and server/pages-functions-plugin.ts
 * locally.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/get_public_story_plan with the public
 * anon key, src/lib/pageHeadWords.ts and server/plain-page-head.ts. If the database can't be
 * reached, the page goes out unchanged.
 * Never logged: the request, the visitor or any plan text (CLAUDE.md rule 12).
 */
import { sampleAtlasPageHeadWords } from '../src/lib/pageHeadWords';
import type { DatabaseSettings } from './link-preview.ts';
import { readForPage, standInPage } from './page-read.ts';
import {
  pageNotIndexed,
  pageWithHead,
  readIndexPage,
  type PlainPageHead,
} from './plain-page-head.ts';

/** A shared plan's address: the story, the area's part of the address and an entry, if any. */
export interface SampleAtlasAddress {
  storySlug: string;
  areaPath: string;
  itemId: string | null;
}

/** What the head needs: the story's title and author, and the areas its writer shares. */
export interface SampleAtlasFacts {
  storyTitle: string;
  /** The writer's pen name or username, or a classic's real author. */
  authorName: string;
  /** The areas shown to readers ("characters", "bible"), as get_public_story_plan() names them. */
  sharedAreas: string[];
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface SampleAtlasHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The facts for a story's plan, or null when visitors may not see it. */
  findHead: (storySlug: string) => Promise<SampleAtlasFacts | null>;
}

/**
 * Each area's part of the address and its name in get_public_story_plan()'s answer. The same map
 * as areaPaths in src/features/atlas/lib/publicPlanAreas.ts (a test keeps the two equal); it is
 * copied because that file's types reach the app's own imports, which the server build can't
 * read.
 */
export const sampleAtlasAreaPaths: Readonly<Record<string, string>> = {
  characters: 'characters',
  map: 'relationship_map',
  'family-tree': 'family_tree',
  world: 'bible',
  timeline: 'timeline',
};

/**
 * The area an address part names.
 *
 * @param areaPath - the part after /atlas/ ("map")
 * @returns the area's name ("relationship_map"), or null when the part names none
 */
function areaFromPath(areaPath: string): string | null {
  return Object.hasOwn(sampleAtlasAreaPaths, areaPath)
    ? (sampleAtlasAreaPaths[areaPath] ?? null)
    : null;
}

/** Story addresses as the app makes them: lower-case letters, digits and hyphens. */
const storySlugPattern = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
/** An entry's part of the address: an ID, never a slash, space or quote. */
const itemIdPattern = /^[A-Za-z0-9_-]{1,80}$/;

/**
 * Reads a shared plan's address from a path.
 *
 * @param pathname - the request's path, for example "/s/ion/atlas/characters"
 * @returns the address, or null for any other path (a story page or chapter included)
 */
export function parseSampleAtlasAddress(pathname: string): SampleAtlasAddress | null {
  const parts = pathname.replace(/\/+$/, '').split('/');
  // ["", "s", story, "atlas", area] or the same with the entry after it.
  if (parts[1] !== 's' || parts[3] !== 'atlas') return null;
  if (parts.length !== 5 && parts.length !== 6) return null;
  const address = { storySlug: parts[2] ?? '', areaPath: parts[4] ?? '', itemId: parts[5] ?? null };
  return isWellFormed(address) ? address : null;
}

/**
 * Whether an address's parts look as the app makes them: a story slug, a known area and, if
 * there is one, an entry ID with no slash, space or quote.
 *
 * @param address - the parts read from the path
 * @returns true when every part is well formed
 */
function isWellFormed(address: SampleAtlasAddress): boolean {
  if (!storySlugPattern.test(address.storySlug)) return false;
  if (areaFromPath(address.areaPath) === null) return false;
  return address.itemId === null || itemIdPattern.test(address.itemId);
}

/** The parts of get_public_story_plan()'s answer this file reads. */
interface PublicPlanRow {
  outcome?: string;
  story?: { title?: string; writer_name?: string };
  areas?: string[];
}

/**
 * Asks the database what a visitor may see of a story's plan.
 *
 * @param settings - the Supabase address and public anon key
 * @param storySlug - the story's slug
 * @returns the facts, or null when the plan isn't there for visitors
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchSampleAtlasHead(
  settings: DatabaseSettings,
  storySlug: string,
): Promise<SampleAtlasFacts | null> {
  // Step 1: the same read the readers' page makes, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/get_public_story_plan`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ story_slug: storySlug }),
    },
  );
  if (!response.ok) throw new Error(`get_public_story_plan answered ${response.status}`);
  // Step 2: "not_found", or a plan with no title, has no head.
  const row = (await response.json()) as PublicPlanRow | null;
  return sampleAtlasFactsFrom(row);
}

/**
 * Turns get_public_story_plan()'s answer into the head's facts.
 *
 * @param row - the answer
 * @returns the facts, or null when the answer names no plan a visitor may see
 */
export function sampleAtlasFactsFrom(row: PublicPlanRow | null): SampleAtlasFacts | null {
  if (row === null || row.outcome !== 'ok') return null;
  const storyTitle = row.story?.title ?? '';
  if (storyTitle === '') return null;
  return {
    storyTitle,
    authorName: row.story?.writer_name ?? '',
    sharedAreas: Array.isArray(row.areas) ? row.areas : [],
  };
}

/**
 * A shared plan's head.
 *
 * @param facts - the story's title and author
 * @param siteName - the site's name from index.html, for the description
 * @returns the head in English, the plain address's language (LANG-1)
 */
export function sampleAtlasHead(facts: SampleAtlasFacts, siteName: string): PlainPageHead {
  const words = sampleAtlasPageHeadWords(
    'en',
    { title: facts.storyTitle, author: facts.authorName },
    siteName,
  );
  return {
    title: words.title,
    description: words.description,
    language: 'en',
    robots: 'index',
    visible: { heading: words.heading, paragraphs: [words.description] },
  };
}

/**
 * Answers a request for a shared plan's page with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the plan
 * @returns the page with its head, noindex when visitors may not see that area, and unchanged
 *   when the database can't be reached
 */
export async function handleSampleAtlasPage(
  request: Request,
  host: SampleAtlasHost,
): Promise<Response> {
  // Step 1: the page itself; anything but a shared plan's address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const address = parseSampleAtlasAddress(url.pathname);
  if (address === null) return page;
  const read = await readIndexPage(page);
  if (read === null) return page;
  const answer = { status: page.status, headers: page.headers };
  // Step 2: the facts; a database that can't be reached leaves the page as it is.
  let facts: SampleAtlasFacts | null;
  try {
    facts = await host.findHead(address.storySlug);
  } catch {
    console.warn('Atlas head: the database could not be reached; the page went out unchanged.');
    return standInPage(read.html, answer.status, answer.headers);
  }
  // Step 3: no plan, or an area the writer keeps private: not indexable, as the screen says.
  const area = areaFromPath(address.areaPath);
  if (facts === null || area === null || !facts.sharedAreas.includes(area)) {
    return pageNotIndexed(read.html, answer);
  }
  const path = url.pathname.replace(/\/+$/, '');
  return pageWithHead(read.html, sampleAtlasHead(facts, read.siteName), {
    ...answer,
    canonicalUrl: `${url.origin}${path}`,
    siteName: read.siteName,
  });
}
