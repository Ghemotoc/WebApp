/**
 * The reads a robot's page needs for its links besides its lists of stories (S1-E5-35, part 2).
 *
 * Why a file of its own: a person's page leaves these reads to the app, which asks for them only
 * once the page shows, so they are no part of the first screen (start-data.ts).
 * Who calls it: server/start-data.ts, for robots only; their answers are kept for the next robot
 * (crawler-list-cache.ts). What it calls: nothing.
 */

/** One read: a database function and its arguments. */
export interface LinkRead {
  target: string;
  body: Record<string, unknown>;
}

/** The guides as cards, which hold all a link and the guides' order need (S1-E5-42). */
function guideCards(language: string): LinkRead {
  return {
    target: 'rpc/guide_cards',
    body: { visitor_country: '', wanted_language: language },
  };
}

/** The live guide areas, as the page's head asks for them (guide-head.ts). */
function guideAreas(language: string): LinkRead {
  return {
    target: 'rpc/website_content',
    body: { wanted_kind: 'guide_area', visitor_country: '', wanted_language: language },
  };
}

/**
 * The reads behind a story's, a chapter's or the guides' own links.
 *
 * @param path - the path without its language or a slash at the end
 * @param language - the language of the page
 * @returns the reads; none for any other page
 */
export function ownLinkReads(path: string, language: string): LinkRead[] {
  // Step 1: a story's facts, and on its own page the writer's other works too.
  const [, slug, chapterCode] = /^\/s\/([^/]+)(?:\/([a-z0-9]{8}))?$/.exec(path) ?? [];
  if (slug !== undefined) {
    const story = { target: 'rpc/get_story_page', body: { story_slug: slug } };
    const works = { target: 'rpc/more_by_writer', body: { story_slug: slug } };
    return chapterCode === undefined ? [story, works] : [story];
  }
  // Step 2: the Guides home and an area list their guides.
  if (!/^\/guides(?:\/[^/]+)?$/.test(path)) return [];
  return [guideCards(language), guideAreas(language)];
}

/**
 * The read that follows a member's story: whether search engines may list its writer's profile.
 *
 * @param target - the read that was just answered
 * @param answer - its answer
 * @returns the second read, or null for a classic, an unknown story and any other read
 */
export function profileReadAfter(target: string, answer: unknown): LinkRead | null {
  if (target !== 'rpc/get_story_page') return null;
  const writer = (answer as { writer?: { handle?: unknown; classic_author?: unknown } } | null)
    ?.writer;
  if (typeof writer?.handle !== 'string' || (writer.classic_author ?? null) !== null) return null;
  return { target: 'rpc/profile_search_head', body: { wanted_handle: writer.handle } };
}
