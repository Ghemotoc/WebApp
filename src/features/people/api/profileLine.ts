/**
 * Saves the line under a profile's name and the person's website (C04, board C04-Profile, user
 * story 3.4).
 *
 * Who calls it: hooks/useSaveHeadlineAndWebsite.ts (Settings › Headline and bio).
 * What it calls next: set_my_headline_and_website() (…_c04_profile_tagline_website.sql), which
 * applies the account gate, trims the headline to one line, adds https:// to an address typed
 * without it and refuses anything that isn't a web address.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The longest headline (the database checks it too). */
export const headlineMaxLength = 80;

/** Why saving failed, in words the form can explain. */
export type HeadlineFailure = 'read_only' | 'headline_too_long' | 'bad_website' | 'unreachable';

/** The error a refused save throws. */
export class HeadlineError extends Error {
  constructor(public readonly failure: HeadlineFailure) {
    super(`Saving the headline and website failed: ${failure}`);
  }
}

/** The headline and website as saved. */
export interface SavedHeadline {
  headline: string;
  websiteUrl: string | null;
}

/**
 * Names the reason a save was refused.
 *
 * @param code - Postgres's error code
 * @param message - the database's own words, which say which of the two fields was wrong
 * @returns the reason
 */
function failureFrom(code: string, message: string): HeadlineFailure {
  if (code === '42501') return 'read_only';
  if (code !== '23514') return 'unreachable';
  // Step 1: both rules share one code; the headline's message names the headline.
  return message.includes('headline') ? 'headline_too_long' : 'bad_website';
}

/**
 * Saves the signed-in person's headline and website together.
 *
 * @param client - the shared Supabase client
 * @param headline - the new headline; empty clears it
 * @param website - the new address; empty clears it
 * @returns both as saved
 * Errors: throws HeadlineError (read_only, headline_too_long, bad_website or unreachable).
 */
export async function saveMyHeadlineAndWebsite(
  client: AppSupabaseClient,
  headline: string,
  website: string,
): Promise<SavedHeadline> {
  const { data, error } = await client.rpc('set_my_headline_and_website', {
    new_headline: headline,
    new_website: website,
  });
  if (error !== null) throw new HeadlineError(failureFrom(error.code, error.message));
  const row = data as { headline: string; website_url: string | null };
  return { headline: row.headline, websiteUrl: row.website_url };
}
