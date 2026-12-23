/**
 * useSignUpMarket: the visitor's country and the signed tokens the sign-up sends (story S1-E2-10). The ages that apply come from the country the person picks and
 * the age rules by country (useAgeRules, MARKETS-1), no longer from the market.
 *
 * Who calls it: SignUpPage. What it calls: api/signupContext.ts.
 * Rules: sign-up is open from every country, unknown included (Robert, 30 Nov 2026: "Yes" to sign-up
 * open from any country; the eleven are focus markets, not limits). It was closed outside the open
 * markets once sign-up was public (17 Oct 2026, Q6); the database makes the same decision in
 * sign_up_market_outcome(), where only the country's age rule can still refuse. The token is asked
 * for again every 4 minutes, because the database accepts it for 10.
 */
import { useQuery } from '@tanstack/react-query';

import { fetchSignupCountry, unknownSignupCountry, type SignupCountry } from '../api/signupContext';

/** How often to ask for a fresh token, in milliseconds (it lasts 10 minutes). */
const tokenRefresh = 4 * 60_000;

/** What the sign-up page needs to know. */
export interface SignUpMarket {
  country: string | null;
  token: string | null;
  /** The province or state in Canada and the US, whose own ages may apply (REGION-1), or null. */
  region: string | null;
  /** The signed region token the sign-up sends, or null. */
  regionToken: string | null;
  /** The signed scrambled IP token for the returning-user check (bundle ADMIN-2, part f2). */
  ipToken: string | null;
}

/**
 * Follows the visitor's market.
 *
 * @returns the country and the tokens
 */
export function useSignUpMarket(): SignUpMarket {
  const signupCountry = useQuery<SignupCountry>({
    queryKey: ['signup-country'],
    staleTime: tokenRefresh,
    refetchInterval: tokenRefresh,
    queryFn: fetchSignupCountry,
  });
  // The country, region and tokens from the connection, once known; every country may sign up.
  return signupCountry.data ?? unknownSignupCountry;
}
