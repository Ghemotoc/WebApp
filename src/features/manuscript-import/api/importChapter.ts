/**
 * Saves one imported chapter as a draft (story S1-E3-31).
 *
 * Who calls it: hooks/useSaveChapters.ts. What it calls: import_chapter(), which adds the chapter
 * after the story's last one and answers the same way when the same ID comes a second time.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The database's code for a text or title that it doesn't accept (check_violation). */
const NOT_ACCEPTED = '23514';

/** What import_chapter() can answer. */
const outcomes = ['ok', 'not_active', 'not_found', 'is_translation', 'refused'] as const;

/** One of its answers. */
export type ImportOutcome = (typeof outcomes)[number];

/** The chapter that is sent. */
export interface ImportedChapter {
  id: string;
  title: string;
  body: string;
}

/**
 * Sends the chapter.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story's address
 * @param chapter - its ID, title and Markdown
 * @returns "ok", or why it wasn't saved; "refused" when the database doesn't accept the chapter
 * @throws when the database can't be reached or answers something unexpected
 */
export async function importChapter(
  client: AppSupabaseClient,
  storySlug: string,
  { id, title, body }: ImportedChapter,
): Promise<ImportOutcome> {
  const { data, error } = await client.rpc('import_chapter', {
    story_slug: storySlug,
    new_chapter_id: id,
    title,
    body,
  });
  // The database doesn't accept this chapter, so a second try can't help (S1-E3-39).
  if (error?.code === NOT_ACCEPTED) return 'refused';
  if (error !== null) throw new Error(`Could not save the chapter: ${error.message}`);
  const answer = data as { outcome?: string } | null;
  const outcome = outcomes.find((known) => known === answer?.outcome);
  if (outcome === undefined) throw new Error('Unexpected answer from import_chapter.');
  return outcome;
}
