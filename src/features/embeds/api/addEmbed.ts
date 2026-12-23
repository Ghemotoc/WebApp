/**
 * Adding a music or video card from a pasted link (story S1-E3-10; ADR 0008).
 *
 * Who calls it: useEmbeds (the Add music or video dialog in the editor) and embedFailure.ts, which
 * turns a refusal into words.
 * What it calls next: POST /api/embed (server/embeds.ts), which reads the link, asks the service's
 * oEmbed for the title and saves the card as the writer.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import {
  embedFailureSchema,
  embedResponseSchema,
  type EmbedFailure,
  type EmbedResponse,
} from '@/schemas/embed';

/** Why a card wasn't added, with the minutes to wait for the hourly limit. */
export class EmbedAddError extends Error {
  readonly failure: EmbedFailure;
  readonly waitMinutes: number | undefined;

  /**
   * @param failure - one of the reasons in src/schemas/embed.ts
   * @param waitMinutes - for too_many, how long to wait
   */
  constructor(failure: EmbedFailure, waitMinutes?: number) {
    super(`The card wasn't added: ${failure}`);
    this.name = 'EmbedAddError';
    this.failure = failure;
    this.waitMinutes = waitMinutes;
  }
}

/** What the dialog sends. */
export interface EmbedAddition {
  chapterId: string;
  link: string;
}

/**
 * Adds a card to one of the writer's chapters.
 *
 * @param client - the shared Supabase client (for the sign-in token)
 * @param addition - the chapter and the pasted link
 * @returns the new card: its ID, service, what to play and its title
 * @throws EmbedAddError with the reason, "unreachable" when our server didn't answer
 */
export async function addChapterEmbed(
  client: AppSupabaseClient,
  addition: EmbedAddition,
): Promise<EmbedResponse> {
  const { data } = await client.auth.getSession();
  const token = data.session?.access_token;
  if (token === undefined) throw new EmbedAddError('signed_out');
  const response = await fetch('/api/embed', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify(addition),
  }).catch(() => null);
  if (response === null) throw new EmbedAddError('unreachable');
  const answer: unknown = await response.json().catch(() => null);
  const card = embedResponseSchema.safeParse(answer);
  if (response.ok && card.success) return card.data;
  const refusal = embedFailureSchema.safeParse(answer);
  if (refusal.success) throw new EmbedAddError(refusal.data.error, refusal.data.waitMinutes);
  throw new EmbedAddError('unreachable');
}
