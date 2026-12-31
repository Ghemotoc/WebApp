/**
 * The one premium check, as the screens read it (bundle PREMIUM, story PREMIUM-1; Robert, 30 Nov
 * 2026).
 *
 * Who calls it: ../hooks/usePremium.ts. What it calls next: my_premium() in
 * supabase/migrations/…_premium1_premium_check.sql, which asks can_use_premium() for each feature.
 * The database checks every premium feature and every free limit again; the screens only use the
 * answer to decide what to show.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The premium features, the same fixed list as can_use_premium() in the database. */
export type PremiumFeature = 'atlas_series' | 'atlas_pdf' | 'story_stats_deep' | 'atlas_unlimited';

/** The Atlas items the free plan keeps a limited number of per story, once premium closes. */
export type FreeLimitKind = 'characters' | 'world_entries' | 'ideas' | 'detail_groups' | 'acts';

/** What the signed-in account may use of premium. */
export interface Premium {
  /** True until payments exist: every premium feature is open to everyone (Robert, 30 Nov 2026). */
  openToAll: boolean;
  /** For each feature, whether this account may use it now. */
  features: Record<PremiumFeature, boolean>;
  /** How many of each Atlas item the free plan keeps per story once premium closes. */
  freeLimits: Record<FreeLimitKind, number>;
  /**
   * When this member's free Pro ends (ISO time). Null without Pro, and null until plans open,
   * because the free months start on that day (OPEN-SIGNUP, S1-E2-33; Robert, 28 Dec 2026).
   */
  proUntil: string | null;
  /**
   * Why the member has Pro: an invite link (24 months) or joining by 31 Jan 2027 (12 months). Null
   * without Pro, or once it has ended.
   */
  proReason: 'invite_link' | 'early_member' | null;
}

/** The hint the database gives when a free writer is at a free limit. */
export const freeLimitHint = 'free_limit';

/**
 * Reads what the signed-in account may use of premium.
 *
 * @param client - the signed-in Supabase client
 * @returns whether premium is open to all, each feature's answer and the free limits
 * @throws Error when the database refuses (signed out) or can't be reached
 */
export async function fetchMyPremium(client: AppSupabaseClient): Promise<Premium> {
  const { data, error } = await client.rpc('my_premium');
  if (error !== null) throw new Error(`Could not read premium: ${error.message}`);
  return data as unknown as Premium;
}
