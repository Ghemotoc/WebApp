/**
 * Gets the cover that a writer uploaded, for the card of a story or chapter (S1-E18-61).
 *
 * The database decides which cover may show: link_card_story_details() sends an address only for a
 * picture that a visitor may see, and never for a plain or hidden cover. This file only opens that
 * address. Whatever goes wrong here, the card shows the automatic cover, as it did before.
 *
 * Who calls it: worker.ts. What it calls: the Storage API, and the reader that index.ts hands in
 * (cover-picture.ts). Nothing is logged but the kind of problem. Tested by worker.test.ts.
 */
import type { CoverPicture } from './cover-picture.ts';
import type { CardDetails, StoryCardDetails } from './cards.ts';

/** The private bucket that the covers live in. */
const COVER_BUCKET = 'covers';
/** The largest cover file that is read: the bucket's own limit. */
const MAX_COVER_BYTES = 5 * 1024 * 1024;

/** What it needs from the worker. */
export interface OwnCoverOptions {
  supabaseUrl: string;
  serviceRoleKey: string;
  fetchFunction?: typeof fetch;
  /** Reads the file and finds its color; null or an error for a file it can't read. */
  readCover?: (bytes: Uint8Array) => Promise<CoverPicture | null>;
}

/**
 * The address of a card's uploaded cover.
 *
 * @param details - the card's details
 * @returns the address, or null when the database sent none
 */
export function ownCoverPath(details: CardDetails): string | null {
  return 'cover' in details ? ((details.cover as StoryCardDetails['cover']).picture ?? null) : null;
}

/** Opens one cover file; null when it isn't there or is too large. */
async function openCover(options: OwnCoverOptions, path: string): Promise<Uint8Array | null> {
  const fetchFunction = options.fetchFunction ?? fetch;
  const address = path.split('/').map(encodeURIComponent).join('/');
  const response = await fetchFunction(`${options.supabaseUrl}/storage/v1/object/${COVER_BUCKET}/${address}`, {
    method: 'GET',
    headers: { apikey: options.serviceRoleKey, Authorization: `Bearer ${options.serviceRoleKey}` },
  });
  if (!response.ok) return null;
  const bytes = new Uint8Array(await response.arrayBuffer());
  return bytes.length > MAX_COVER_BYTES ? null : bytes;
}

/**
 * A card's details with the writer's own cover ready to draw.
 *
 * @param options - the worker's options
 * @param details - the card's details
 * @returns the details with the cover, or the same details when there is none or it can't be read
 */
export async function withOwnCover(options: OwnCoverOptions, details: CardDetails): Promise<CardDetails> {
  const path = ownCoverPath(details);
  if (path === null || options.readCover === undefined) return details;
  try {
    const bytes = await openCover(options, path);
    const own = bytes === null ? null : await options.readCover(bytes);
    if (own === null) {
      console.error('link-cards: a cover could not be opened, so its card shows the automatic one');
      return details;
    }
    return { ...details, cover: { ...(details as StoryCardDetails).cover, own } } as CardDetails;
  } catch (error) {
    // Only the kind of problem: never the address or what the file holds (CLAUDE.md, no member data in logs).
    console.error(`link-cards: a cover could not be read: ${error instanceof Error ? error.name : 'unknown'}`);
    return details;
  }
}
