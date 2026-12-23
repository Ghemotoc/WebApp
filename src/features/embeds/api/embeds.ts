/**
 * Reading music and video cards for the screens (story S1-E3-10; ADR 0008). Adding one is in
 * addEmbed.ts, a file of its own: this one loads with every first page, because the reader's
 * chapter uses it, and only the editor adds cards.
 *
 * Who calls it: the hooks in ../hooks (the editor's card and the writer's preview) and the
 * reader's chapter (src/features/reading/api/chapter.ts).
 * What it calls next: the database function my_embeds() (…_s1_e3_10_music_and_video.sql) for the
 * writer's own cards.
 * Nothing here loads anything from the music or video service: that happens only in the reader's
 * player, after play is pressed (ChapterEmbed).
 */
import type { Json } from '@/lib/database.types';
import { isEmbedService, type EmbedService } from '@/lib/embed-services';
import type { AppSupabaseClient } from '@/lib/supabase';

/** One card, as the screens draw it. */
export type EmbedView =
  | {
      state: 'visible';
      service: EmbedService;
      mediaPath: string;
      title: string | null;
      authorName: string | null;
    }
  | { state: 'removed' };

/**
 * A text from the card's JSON, or null.
 *
 * @returns the text when it is a non-empty string
 */
function textOrNull(value: Json | undefined): string | null {
  return typeof value === 'string' && value !== '' ? value : null;
}

/**
 * One card from the database's JSON (embed_json()).
 *
 * @returns the view, or null for anything that isn't a card
 */
function viewFrom(value: Json | undefined): EmbedView | null {
  if (value === null || value === undefined || typeof value !== 'object' || Array.isArray(value)) {
    return null;
  }
  if (value.state === 'removed') return { state: 'removed' };
  if (value.state !== 'visible' || !isEmbedService(value.service)) return null;
  const mediaPath = textOrNull(value.media_path);
  if (mediaPath === null) return null;
  return {
    state: 'visible',
    service: value.service,
    mediaPath,
    title: textOrNull(value.title),
    authorName: textOrNull(value.author_name),
  };
}

/**
 * Reads the cards map from get_chapter() or my_embeds().
 *
 * @param json - {"<card ID>": card}
 * @returns the views by card ID; entries that aren't cards are left out
 */
export function embedViewsFromJson(json: Json | null | undefined): Record<string, EmbedView> {
  if (json === null || json === undefined || typeof json !== 'object' || Array.isArray(json)) {
    return {};
  }
  const views: Record<string, EmbedView> = {};
  for (const [embedId, value] of Object.entries(json)) {
    const view = viewFrom(value);
    if (view !== null) views[embedId] = view;
  }
  return views;
}

/**
 * The writer's own cards, for the editor and the preview.
 *
 * @param client - the shared Supabase client
 * @param embedIds - the cards in the text
 * @returns the views by card ID; anyone else's cards are left out by the database
 * Errors: throws when the database can't be reached.
 */
export async function fetchMyEmbeds(
  client: AppSupabaseClient,
  embedIds: string[],
): Promise<Record<string, EmbedView>> {
  if (embedIds.length === 0) return {};
  const { data, error } = await client.rpc('my_embeds', { embed_ids: embedIds });
  if (error !== null) throw new Error(`Could not read the music and video cards: ${error.message}`);
  return embedViewsFromJson(data);
}
