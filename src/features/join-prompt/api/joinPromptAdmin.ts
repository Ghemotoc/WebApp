/**
 * joinPromptAdmin: the promotion lines of the join prompt for visitors, for Staff › Website ›
 * Join prompt (board A19's note: "staff-edited copy with an end date").
 *
 * Who calls it: hooks/useJoinPromptPromotions.ts.
 * What it calls next: admin_join_prompt_promotions(), admin_save_join_prompt_promotion() and
 * admin_remove_join_prompt_promotion() in …_newlook_a19_join_prompt.sql. Each checks the staff
 * member's website area (view to list, act to change) and writes the audit log.
 * Since PLANS-1 the same lines also hold the offer banner above the top bar (board A10c): each
 * line has a placement, and Staff › Website › Offer banner edits the banner's lines.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * The two places a promotion line shows (join_prompt_promotions.placement, PLANS-1): the join
 * prompt's line (board A19) and the offer banner above the top bar for visitors (board A10c).
 */
export const promotionPlacements = ['join_prompt', 'offer_banner'] as const;
export type PromotionPlacement = (typeof promotionPlacements)[number];

/** One promotion line as the tab shows it. */
export interface JoinPromptPromotion {
  id: string;
  /** Where it shows: the join prompt or the offer banner. */
  placement: PromotionPlacement;
  /** The interface language it shows in ("en", "ro"). */
  languageCode: string;
  words: string;
  /** When it starts showing (ISO date and time). */
  showsFrom: string;
  /** When it stops showing, or null for no end. */
  endsAt: string | null;
  /** True while it shows now. */
  isLive: boolean;
}

/** A line to save: a new one (no id) or a change. */
export interface JoinPromptPromotionDraft {
  id: string | null;
  /** Where it shows; a change keeps it. */
  placement: PromotionPlacement;
  languageCode: string;
  words: string;
  /** Null: from now. */
  showsFrom: Date | null;
  /** Null: no end. */
  endsAt: Date | null;
}

/** Why a change failed, in words the tab can say. */
export class JoinPromptChangeError extends Error {
  readonly failure: 'notAllowed' | 'refused' | 'failed';

  constructor(failure: 'notAllowed' | 'refused' | 'failed', message: string) {
    super(message);
    this.failure = failure;
  }
}

/** The longest line the database takes (join_prompt_promotions_words_length). */
export const longestPromotionLine = 120;

const promotionsSchema = z.array(
  z.object({
    id: z.string(),
    // Lines saved before PLANS-1 belong to the join prompt.
    placement: z.enum(promotionPlacements).default('join_prompt'),
    language_code: z.string(),
    words: z.string(),
    shows_from: z.string(),
    ends_at: z.string().nullable(),
    is_live: z.boolean(),
  }),
);

/**
 * Turns a database refusal into a failure the tab can explain.
 *
 * @param error - the refusal
 * @returns the error to throw
 */
function changeErrorFrom(error: { code?: string; message: string }): JoinPromptChangeError {
  // 42501: no website area to change; 23514: unknown language, empty words or end before start.
  if (error.code === '42501') return new JoinPromptChangeError('notAllowed', error.message);
  if (error.code === '23514') return new JoinPromptChangeError('refused', error.message);
  return new JoinPromptChangeError('failed', error.message);
}

/**
 * Reads every line, live or not.
 *
 * @param client - the shared Supabase client
 * @returns the lines, by language and newest start first
 * @throws when the database refuses or can't be reached
 */
export async function fetchJoinPromptPromotions(
  client: AppSupabaseClient,
): Promise<JoinPromptPromotion[]> {
  const { data, error } = await client.rpc('admin_join_prompt_promotions');
  if (error !== null) throw new Error(error.message);
  return promotionsSchema.parse(data).map((row) => ({
    id: row.id,
    placement: row.placement,
    languageCode: row.language_code,
    words: row.words,
    showsFrom: row.shows_from,
    endsAt: row.ends_at,
    isLive: row.is_live,
  }));
}

/**
 * Saves a new line or a change.
 *
 * @param client - the shared Supabase client
 * @param draft - the line
 * @returns the line's id
 * @throws JoinPromptChangeError, saying why it was refused
 */
export async function saveJoinPromptPromotion(
  client: AppSupabaseClient,
  draft: JoinPromptPromotionDraft,
): Promise<string> {
  const { data, error } = await client.rpc('admin_save_join_prompt_promotion', {
    wanted_language: draft.languageCode,
    new_words: draft.words,
    promotion_id: draft.id ?? undefined,
    new_shows_from: draft.showsFrom?.toISOString(),
    new_ends_at: draft.endsAt?.toISOString(),
    new_placement: draft.placement,
  });
  if (error !== null) throw changeErrorFrom(error);
  return data;
}

/**
 * Takes a line off.
 *
 * @param client - the shared Supabase client
 * @param promotionId - the line's id
 * @throws JoinPromptChangeError, saying why it was refused
 */
export async function removeJoinPromptPromotion(
  client: AppSupabaseClient,
  promotionId: string,
): Promise<void> {
  const { error } = await client.rpc('admin_remove_join_prompt_promotion', {
    promotion_id: promotionId,
  });
  if (error !== null) throw changeErrorFrom(error);
}
