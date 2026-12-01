/**
 * Reads the live writing guides (story GUIDES-1).
 *
 * Who calls it: the Guides pages (GUIDES-2) and the app's guide bands (GUIDES-5), through their
 * hooks; the server's sitemap and page head read the same function on their own (GUIDES-3).
 * What it calls next: published_guides() in …_guides1_guide_content_kind.sql, which returns only
 * live guides, in the visitor's language or else in English (LOCALISE-2), without the staff's
 * review date. Each row is parsed with the guide schema in src/schemas/guides.ts.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import { guideContentSchema, type PublishedGuide } from '@/schemas/guides';
import { websiteErrorFrom, type Visitor } from '@/features/website/api/websiteContentStore';

/** A published_guides() row as the database gives it. */
interface PublishedGuideRow {
  entry_key: string;
  language_code: string;
  content: Json;
  updated_on: string;
}

/**
 * Parses the rows, leaving out any guide whose content doesn't fit the schema: a guide saved by
 * an older editor never breaks the whole list. The ones left out are named in the console so the
 * gap is seen (CLAUDE.md: never swallow an error silently).
 *
 * @param rows - the rows published_guides() returned
 * @returns the guides that fit, in the database's order (area, then place in the area)
 */
export function guidesFromRows(rows: readonly PublishedGuideRow[]): PublishedGuide[] {
  const guides: PublishedGuide[] = [];
  for (const row of rows) {
    // Step 1: check the content against the contract.
    const parsed = guideContentSchema.safeParse(row.content);
    if (!parsed.success) {
      console.warn(`The guide "${row.entry_key}" doesn't fit the guide schema and is left out.`);
      continue;
    }
    // Step 2: keep it in the app's own words.
    guides.push({
      key: row.entry_key,
      languageCode: row.language_code,
      content: parsed.data,
      updatedOn: row.updated_on,
    });
  }
  return guides;
}

/**
 * Reads the live guides for a visitor, optionally for one area only.
 *
 * @param client - the shared Supabase client
 * @param visitor - the country from the connection and the interface language
 * @param areaKey - an area's address such as "characters", or undefined for every area
 * @returns the guides, in their areas' order
 * @throws WebsiteContentError when the database can't be reached
 */
export async function readPublishedGuides(
  client: AppSupabaseClient,
  visitor: Visitor,
  areaKey?: string,
): Promise<PublishedGuide[]> {
  const { data, error } = await client.rpc('published_guides', {
    visitor_country: visitor.country ?? undefined,
    wanted_language: visitor.language,
    wanted_area: areaKey,
  });
  if (error !== null) throw websiteErrorFrom(error);
  return guidesFromRows(data);
}
