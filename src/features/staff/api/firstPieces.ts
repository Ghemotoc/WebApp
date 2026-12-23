/**
 * Reads the first pieces that wait for a comment, for the staff Metrics page (story S1-E15-08,
 * bundle FIRST-PIECES-1).
 *
 * Who calls it: hooks/useFirstPieces.ts.
 * What it calls next: admin_first_pieces_waiting() (…_s1_e15_08_first_pieces_waiting.sql), which
 * answers only the owner and admins in a staff session. It holds what a visitor can open already:
 * titles, the writer's public name and the piece's address.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { listOf, MarchNumbersError, numberOrNull, objectOf } from './marchNumbers';

/** One first piece nobody but its writer has commented on. */
export interface FirstPiece {
  storyTitle: string;
  /** Null when the chapter has no title. */
  chapterTitle: string | null;
  /** The piece's address, "/s/<story>/<chapter>". */
  address: string;
  /** The writer's pen name, or their @username. */
  writerName: string;
  /** When it first came out, as the database sends it. */
  publishedAt: string;
}

/** The list, longest wait first, and how many wait in total (the list stops at 100). */
export interface FirstPiecesWaiting {
  total: number;
  pieces: FirstPiece[];
}

/**
 * The answer in the page's words.
 *
 * @param answer - what admin_first_pieces_waiting() returned
 * @returns the pieces and their total
 */
export function firstPiecesFromAnswer(answer: Json): FirstPiecesWaiting {
  const { total, pieces } = objectOf(answer);
  // Every text is always sent; the empty one is only the safe reading of a broken answer.
  const text = (value: Json | undefined) => (typeof value === 'string' ? value : '');
  return {
    total: numberOrNull(total) ?? 0,
    pieces: listOf(pieces).map((row) => ({
      storyTitle: text(row.story_title),
      chapterTitle: typeof row.chapter_title === 'string' ? row.chapter_title : null,
      address: `/s/${text(row.story_slug)}/${text(row.chapter_code)}`,
      writerName: text(row.writer_name),
      publishedAt: text(row.published_at),
    })),
  };
}

/**
 * Reads the list.
 *
 * @param client - the shared Supabase client
 * @returns the pieces that wait and their total
 * Errors: throws MarchNumbersError('not_allowed') for anyone but the owner and admins (42501),
 *   'unreachable' for anything else.
 */
export async function fetchFirstPieces(client: AppSupabaseClient): Promise<FirstPiecesWaiting> {
  const { data, error } = await client.rpc('admin_first_pieces_waiting');
  if (error !== null) {
    throw new MarchNumbersError(error.code === '42501' ? 'not_allowed' : 'unreachable');
  }
  return firstPiecesFromAnswer(data);
}
