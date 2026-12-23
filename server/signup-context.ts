/**
 * The sign-up context's server side: the visitor's country from the connection, signed so the
 * database can trust it (story S1-E2-10; decided 16 Oct 2026, Q20; 17 Oct 2026, 19:43, Q6a).
 *
 * What it does: Cloudflare puts the country of the visitor's connection on every request
 * (`request.cf.country`, and the `CF-IPCountry` header). This handler reads only that two-letter
 * code and returns it with a token: an HMAC-SHA256 signature over the code and the time, made with
 * the secret SIGNUP_CONTEXT_SECRET. The sign-up form sends the token with the sign-up, and the
 * sign-up trigger checks it with the same secret (kept in Supabase Vault) before storing the code.
 * A token lasts 10 minutes.
 * The province or state (REGION-1, 22 Dec 2026): in Canada and the US some regions have their own
 * age rules (Quebec, Florida …), so for those two countries only the handler also reads Cloudflare's
 * region code (`request.cf.regionCode`) and signs it in a token of its own. The country token stays
 * as it is, because src/lib/viewerCountry.ts sends that one with every request.
 * Never stored, never logged: the IP address. Cloudflare reads it to find the country; since
 * bundle ADMIN-2 part f2 the caller also hands in a token with the address scrambled
 * (server/signup-ip.ts), and only that scrambled value reaches the database (CLAUDE.md rule 12).
 * Who calls it: functions/api/signup-context.ts on Cloudflare Pages and
 * server/pages-functions-plugin.ts locally (with a fake country, LOCAL_FAKE_COUNTRY).
 */

/** The token format's version, first in every token. */
const tokenVersion = 'v1';

/** Cloudflare's codes that are not countries: XX (unknown) and T1 (Tor). */
const notCountries = new Set(['XX', 'T1']);

/** The region token's version, first in every one. */
const regionTokenVersion = 'r1';

/**
 * The countries whose provinces or states have age rules of their own (country_age_rules). The
 * region is read nowhere else (GDPR art. 5(1)(c): no more data than the rule needs). When staff add
 * a region's rule for another country, add the country here too.
 */
const countriesWithRegionRules = new Set(['CA', 'US']);

/** What the form receives. */
export interface SignupContext {
  /** The two-letter country code (ISO 3166-1 alpha-2), or null when it isn't known. */
  country: string | null;
  /** The signed token for the sign-up, or null when there is no country or no secret. */
  token: string | null;
  /** The province or state code in Canada and the US (QC, FL), or null when unknown or elsewhere. */
  region: string | null;
  /** The signed region token for the sign-up, or null when there is no region or no secret. */
  regionToken: string | null;
  /**
   * The signed token with the visitor's scrambled IP address (bundle ADMIN-2, part f2;
   * server/signup-ip.ts), or null when there is no address or no secret.
   */
  ipToken: string | null;
}

/**
 * Reads the country Cloudflare found for the connection.
 *
 * @param request - the incoming request
 * @param cloudflareCountry - request.cf?.country, when Cloudflare provides it
 * @returns the code in upper case, or null for unknown, Tor or anything that isn't a country code
 */
export function countryOfConnection(request: Request, cloudflareCountry?: string): string | null {
  const code = (cloudflareCountry ?? request.headers.get('CF-IPCountry') ?? '').toUpperCase();
  if (!/^[A-Z]{2}$/.test(code) || notCountries.has(code)) return null;
  return code;
}

/**
 * Reads the province or state Cloudflare found, in the countries where one has its own age rules.
 * Only request.cf counts: a visitor could send a region header of their own.
 *
 * @param country - the country of the connection, or null
 * @param cloudflareRegionCode - request.cf?.regionCode (ISO 3166-2, without the country)
 * @returns the code in upper case, or null when it isn't known or the country has no such rules
 */
export function regionOfConnection(
  country: string | null,
  cloudflareRegionCode?: string | null,
): string | null {
  if (country === null || !countriesWithRegionRules.has(country)) return null;
  const code = (cloudflareRegionCode ?? '').toUpperCase();
  return /^[A-Z0-9]{1,3}$/.test(code) ? code : null;
}

/**
 * Signs a text with HMAC-SHA256.
 *
 * @param text - what to sign
 * @param secret - the shared secret
 * @returns the signature in lower-case hexadecimal (the form Postgres's encode(…, 'hex') gives)
 */
export async function hmacHex(text: string, secret: string): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('HMAC', key, encoder.encode(text));
  return Array.from(new Uint8Array(signature), (byte) => byte.toString(16).padStart(2, '0')).join(
    '',
  );
}

/**
 * Makes a token for a country at a moment.
 *
 * @param country - the code
 * @param issuedAtSeconds - Unix time in seconds
 * @param secret - the shared secret
 * @returns "v1.<country>.<seconds>.<signature>"
 */
export async function makeSignupToken(
  country: string,
  issuedAtSeconds: number,
  secret: string,
): Promise<string> {
  const signedPart = `${tokenVersion}.${country}.${String(issuedAtSeconds)}`;
  return `${signedPart}.${await hmacHex(signedPart, secret)}`;
}

/**
 * Makes a token for a province or state at a moment (REGION-1).
 *
 * @param place - the country and the region code
 * @param issuedAtSeconds - Unix time in seconds
 * @param secret - the shared secret
 * @returns "r1.<country>.<region>.<seconds>.<signature>", checked by verified_signup_region()
 */
export async function makeSignupRegionToken(
  place: { country: string; region: string },
  issuedAtSeconds: number,
  secret: string,
): Promise<string> {
  const signedPart = [regionTokenVersion, place.country, place.region, issuedAtSeconds].join('.');
  return `${signedPart}.${await hmacHex(signedPart, secret)}`;
}

/** What the sign-up context is worked out from. */
export interface SignupContextOptions {
  /** request.cf?.country (Cloudflare) or the local fake country. */
  cloudflareCountry?: string;
  /** request.cf?.regionCode, or the local fake region (REGION-1). */
  cloudflareRegionCode?: string | null;
  /** SIGNUP_CONTEXT_SECRET; without it no token is made. */
  secret?: string;
  /** The current time (passed in so tests are exact). */
  now: Date;
  /** The scrambled IP token the caller made (server/signup-ip.ts), or null. */
  ipToken?: string | null;
}

/**
 * Works out the country, the region and their signed tokens for one request.
 * Who calls it: handleSignupContext() below, and server/start-data.ts, which sends the same answer
 * along with a page (SPEED-2), so the two can never differ.
 *
 * @param request - the request
 * @param options - Cloudflare's findings, the secret and the time
 * @returns the context; the tokens are null without a secret
 * Errors: none thrown; nothing is logged.
 */
export async function signupContextOf(
  request: Request,
  options: SignupContextOptions,
): Promise<SignupContext> {
  // Step 1: the country, and a token only when there is both a country and a secret.
  const country = countryOfConnection(request, options.cloudflareCountry);
  const secret = options.secret ?? '';
  const issuedAt = Math.floor(options.now.getTime() / 1000);
  const token =
    country === null || secret === '' ? null : await makeSignupToken(country, issuedAt, secret);
  // Step 2: the same for the province or state, in Canada and the US only (REGION-1).
  const region = regionOfConnection(country, options.cloudflareRegionCode);
  const regionToken =
    country === null || region === null || secret === ''
      ? null
      : await makeSignupRegionToken({ country, region }, issuedAt, secret);
  return { country, token, region, regionToken, ipToken: options.ipToken ?? null };
}

/**
 * Answers GET /api/signup-context.
 *
 * @param request - the request
 * @param options.cloudflareCountry - request.cf?.country (Cloudflare) or the local fake country
 * @param options.cloudflareRegionCode - request.cf?.regionCode, or the local fake region
 * @param options.secret - SIGNUP_CONTEXT_SECRET; without it no token is made (the country then
 *   counts as unknown, which the invited test still admits, Q6b)
 * @param options.now - the current time (passed in so tests are exact)
 * @param options.ipToken - the scrambled IP token the caller made (server/signup-ip.ts), or null
 * @returns 200 with JSON { country, token, region, regionToken, ipToken }, never cached
 * Errors: none thrown; nothing is logged.
 */
export async function handleSignupContext(
  request: Request,
  options: SignupContextOptions,
): Promise<Response> {
  // A country is about this visitor right now, so nothing may cache the answer.
  const body = await signupContextOf(request, options);
  return new Response(JSON.stringify(body), {
    status: 200,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}
