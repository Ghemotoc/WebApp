/**
 * Signed tokens for Apple (ES256) and Google (RS256), with the keys Cloudflare holds as secrets
 * (story S1-E16-42a). WebCrypto only, so no library is added.
 * Who calls it: apns.ts and fcm.ts. What it calls: crypto.subtle.
 */

/** The text as URL-safe base64 without padding (RFC 7515). */
function base64Url(bytes: Uint8Array): string {
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

/** A JSON value as URL-safe base64. */
function encodeJson(value: unknown): string {
  return base64Url(new TextEncoder().encode(JSON.stringify(value)));
}

/** The bytes inside a PEM private key (the .p8 file or the "private_key" of a Google account). */
function keyBytes(pem: string): Uint8Array<ArrayBuffer> {
  const body = pem
    .replace(/-----[^-]+-----/g, '')
    .replace(/\\n/g, '')
    .replace(/\s+/g, '');
  const binary = atob(body);
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
  return bytes;
}

/** Which of the two signatures a token takes. */
export type Signature = 'ES256' | 'RS256';

const algorithms = {
  ES256: {
    load: { name: 'ECDSA', namedCurve: 'P-256' },
    sign: { name: 'ECDSA', hash: 'SHA-256' },
  },
  RS256: {
    load: { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    sign: { name: 'RSASSA-PKCS1-v1_5' },
  },
} as const;

/**
 * Makes a signed JSON Web Token.
 *
 * @param signature - ES256 for Apple, RS256 for Google
 * @param header - extra header fields (Apple needs "kid")
 * @param claims - the token's claims
 * @param privateKeyPem - the PEM private key
 * @returns the token. Errors: throws when the key can't be read
 */
export async function signToken(
  signature: Signature,
  header: Record<string, string>,
  claims: Record<string, unknown>,
  privateKeyPem: string,
): Promise<string> {
  const { load, sign } = algorithms[signature];
  const key = await crypto.subtle.importKey('pkcs8', keyBytes(privateKeyPem), load, false, [
    'sign',
  ]);
  const unsigned = `${encodeJson({ alg: signature, typ: 'JWT', ...header })}.${encodeJson(claims)}`;
  const signed = await crypto.subtle.sign(sign, key, new TextEncoder().encode(unsigned));
  return `${unsigned}.${base64Url(new Uint8Array(signed))}`;
}
