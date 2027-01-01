/**
 * The newest threads of every forum, for Together while the community is young (story S1-E20-03).
 *
 * Who calls it: hooks/useNewestThreads.ts. What it calls next: forum_newest_threads() in
 * supabase/migrations/…_s1_e20_28_forum_icons.sql, which anyone may call, signed out included.
 */
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** One row of forum_newest_threads(), as the database sends it. */
type NewestRow = Database['public']['Functions']['forum_newest_threads']['Returns'][number];

/** One thread in the list. */
export interface NewestThread {
  forumSlug: string;
  forumName: string;
  number: number;
  title: string;
  writerName: string;
  createdAt: string;
  replyCount: number;
}

/**
 * Turns one database row into a thread.
 *
 * @param row - a forum_newest_threads() row
 * @returns the thread
 */
function toThread(row: NewestRow): NewestThread {
  return {
    forumSlug: row.forum_slug,
    forumName: row.forum_name,
    number: Number(row.thread_number),
    title: row.title,
    writerName: row.writer_name,
    createdAt: row.created_at,
    replyCount: row.reply_count,
  };
}

/**
 * Reads the newest threads of every forum, newest first.
 *
 * @param client - the Supabase client
 * @param languageCode - the interface language, for the forum names
 * @returns at most five threads
 * @throws Error when the database can't be reached
 */
export async function fetchNewestThreads(
  client: AppSupabaseClient,
  languageCode: string,
): Promise<NewestThread[]> {
  const { data, error } = await client.rpc('forum_newest_threads', {
    language_code: languageCode,
  });
  if (error) throw new Error(`Could not load the newest threads: ${error.message}`);
  return data.map(toThread);
}
