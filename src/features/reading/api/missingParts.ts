/**
 * missingParts: the parts of a classic collection that aren't in the library yet (boards
 * B21-ClassicMissing and B22-ReaderContents; Robert, 1 Dec 2026: the parts we don't have stay in
 * the contents, greyed out, so readers see what is missing).
 *
 * Who calls it: useMissingParts. What it calls: story_missing_parts(), which answers only for a
 * story the caller may open, with the same checks as the story page.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** One missing part: the position of the chapter it follows (0 = before the first) and its title. */
export interface MissingPart {
  afterPosition: number;
  title: string;
}

/** The database's answer: a list of {after_position, title}, in the work's order. */
const missingPartsSchema = z.array(
  z.object({ after_position: z.number().int().min(0), title: z.string() }),
);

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
  // Step 1: check the shape, then turn the database's names into the app's.
  return missingPartsSchema
    .parse(data)
    .map((part) => ({ afterPosition: part.after_position, title: part.title }));
}
