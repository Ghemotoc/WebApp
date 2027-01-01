/**
 * Reads the sign-up context (the country of the connection and its signed token) and the markets
 * (story S1-E2-10).
 *
 * Who calls it: hooks/useSignUpMarket.ts.
 * What it calls next: our own /api/signup-context (a Cloudflare Pages Function, served locally by
 * server/pages-functions-plugin.ts), and public.markets through markets_select_public.
 * The country is only used to choose what the form says; the sign-up trigger checks the token
 * itself and applies the market rules (…_s1_e2_10_country.sql).
 */
import { startCountry } from '@/lib/startData';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The country of the connection and the token for the sign-up. */
export interface SignupCountry {
  country: string | null;
  token: string | null;
  /** The province or state in Canada and the US, or null (REGION-1). */
  region: string | null;
  /** The signed region token for the sign-up, or null. */
  regionToken: string | null;
  /**
   * The visitor's IP address scrambled and signed (bundle ADMIN-2, part f2), or null. The form
   * passes it on untouched; only the database reads it.
   */
  ipToken: string | null;
}

/** One market: whether it is open. Its ages are in the age rules by country (MARKETS-1). */
export interface Market {
  countryCode: string;
  isOpen: boolean;
}

/** The answer when the function can't be reached: nothing is known. */
export const unknownSignupCountry: SignupCountry = {
  country: null,
  token: null,
  region: null,
  regionToken: null,
  ipToken: null,
};

/**
 * The country of this connection: what the page brought (SPEED-2, src/lib/startData.ts), or else our
 * Pages Function's answer.
 *
 * @returns the country, the region and the tokens; all null when the function can't be reached (the country then
 *   counts as unknown, which the invited test still admits)
 */
export async function fetchSignupCountry(): Promise<SignupCountry> {
  return startCountry() ?? askSignupCountry();
}

/**
 * Asks our Pages Function for the country of this connection now. A page that has been open a while
 * uses it, because the signed country that came with the page gets too old (S1-E5-51).
 *
 * @returns the same as fetchSignupCountry()
 */
export async function askSignupCountry(): Promise<SignupCountry> {
  try {
    const response = await fetch('/api/signup-context', { cache: 'no-store' });
    if (!response.ok) return unknownSignupCountry;
    const body = (await response.json()) as Partial<SignupCountry>;
    return {
      country: typeof body.country === 'string' ? body.country : null,
      token: typeof body.token === 'string' ? body.token : null,
      region: typeof body.region === 'string' ? body.region : null,
      regionToken: typeof body.regionToken === 'string' ? body.regionToken : null,
      ipToken: typeof body.ipToken === 'string' ? body.ipToken : null,
    };
  } catch {
    return unknownSignupCountry;
  }
}

/**
 * Reads every market.
 *
 * @param client - the shared Supabase client
 * @returns the markets
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchMarkets(client: AppSupabaseClient): Promise<Market[]> {
  const { data, error } = await client.from('markets').select('country_code, is_open');
  if (error !== null) throw new Error(`Could not read the markets: ${error.message}`);
  return data.map((market) => ({
    countryCode: market.country_code,
    isOpen: market.is_open,
  }));
}
