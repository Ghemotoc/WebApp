/**
 * missingParts: the parts of a classic collection that aren't in the library yet (boards
 * B21-ClassicMissing and B22-ReaderContents; Robert, 1 Dec 2026: the parts we don't have stay in
 * the contents, greyed out, so readers see what is missing).
 *
 * Who calls it: useMissingParts. What it calls: story_missing_parts(), which answers only for a
 * story the caller may open, with the same checks as the story page.
 */
import { hasFields, isText } from '@/lib/plainChecks';
import type { AppSupabaseClient } from '@/lib/supabase';

/** One missing part: the position of the chapter it follows (0 = before the first) and its title. */
export interface MissingPart {
  afterPosition: number;
  title: string;
}

/**
 * Reads one item of the database's answer, {after_position, title}. Every story page asks for the
 * parts, so the check stays free of zod (src/lib/plainChecks.ts says why, S1-E1-29).
 *
 * @param item - one item of the list
 * @returns the part in the app's own names
 * @throws Error when it has an unexpected shape
 */
function missingPartFrom(item: unknown): MissingPart {
  if (hasFields(item) && isText(item.title)) {
    const { after_position: afterPosition, title } = item;
    const isPosition = typeof afterPosition === 'number' && Number.isInteger(afterPosition);
    if (isPosition && afterPosition >= 0) return { afterPosition, title };
  }
  throw new Error('A missing part has an unexpected shape.');
}

/**
 * Reads a story's missing parts.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @returns the parts in the work's order; empty for a complete work or a story that doesn't open
 * @throws Error when the database can't be reached or answers in an unexpected shape
 */
export async function fetchMissingParts(
  client: AppSupabaseClient,
  slug: string,
): Promise<MissingPart[]> {
  const { data, error } = await client.rpc('story_missing_parts', { story_slug: slug });
  if (error !== null) throw new Error(`Could not read the missing parts: ${error.message}`);
  // The list in the work's order, each part checked and turned into the app's names.
  const answer: unknown = data;
  if (!Array.isArray(answer)) throw new Error('The missing parts have an unexpected shape.');
  return answer.map(missingPartFrom);
}
