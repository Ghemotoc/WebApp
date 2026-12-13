/**
 * offerBanner: the words of the offer banner above the top bar for visitors (bundle PLANS-1,
 * board A10c of the website new look, canvas V61 and V78).
 *
 * Who calls it: hooks/useOfferBanner.ts, for components/OfferBanner.tsx.
 * What it calls next: offer_banner_now() in …_plans_page_and_offer_banner.sql, which returns the
 * staff's banner line live now in the language (English when the language has none), or null once
 * the line has ended, so the banner hides itself after its end date. Staff write the line in
 * Staff › Website › Offer banner. The answer holds nothing private: a visitor reads it signed out.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer: the words, or null when no banner line is live. */
const offerBannerSchema = z.string().nullable();

/**
 * Reads the banner line live now in one interface language.
 *
 * @param client - the shared Supabase client
 * @param languageCode - the interface language ("en", "ro")
 * @returns the words, or null when there is no live line
 * @throws when the database can't be reached or answers something unexpected
 */
export async function fetchOfferBanner(
  client: AppSupabaseClient,
  languageCode: string,
): Promise<string | null> {
  // Step 1: ask the database; it applies the start and end dates and the English fallback.
  const { data, error } = await client.rpc('offer_banner_now', { wanted_language: languageCode });
  if (error !== null) throw new Error(error.message);
  // Step 2: an empty line is no line.
  const words = offerBannerSchema.parse(data);
  return words === null || words.trim() === '' ? null : words;
}
