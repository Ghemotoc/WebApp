/**
 * Reads the ad for the wide reader's two advert rails (bundle WIDE-2; board B18-ReaderWide).
 *
 * Who calls it: hooks/useRailAd.ts. What it calls next: reader_rail_ad() in
 * supabase/migrations/…_wide2_reader_rail_ads.sql, which answers the ad network's ad only once
 * AdSense is switched on and set up, and null otherwise (in a class space, on a story labelled
 * Erotica, for a reader under 16). Only the page's own context is sent, never anything about the
 * reader.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { AdPageContext, SlotAd } from '@/schemas/ads';

import { readSlotAd } from '../lib/readAds';
import { adContextFor } from './ads';

/**
 * The rails' ad for one chapter's page.
 *
 * @param client - the Supabase client, signed in (a visitor never asks)
 * @param context - the chapter's story and language
 * @returns the network's ad, or null when the rails stay empty
 * @throws Error when the database can't be reached or answers in an unexpected shape
 */
export async function fetchRailAd(
  client: AppSupabaseClient,
  context: AdPageContext,
): Promise<SlotAd | null> {
  const { data, error } = await client.rpc('reader_rail_ad', { context: adContextFor(context) });
  if (error !== null) throw new Error(`The reader's rail ads could not be read: ${error.message}`);
  return readSlotAd(data);
}
