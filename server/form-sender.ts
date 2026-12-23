/**
 * Says which connection a public form's message came from, without keeping the IP address (story
 * S1-E10-19, FORM-LIMIT-1; CLAUDE.md rule 12: never store or log an IP address).
 *
 * The database counts messages by this value, so one connection can't send the Contact us form or
 * the report form without end. It is the scrambled address of server/scrambled-ip.ts, whose key
 * changes every month. Without IP_SCRAMBLE_SECRET, or locally where Cloudflare adds no address,
 * there is no value and only the limit on the typed address holds.
 * Who calls it: server/contact.ts and server/notice.ts, which put it inside the signed payload.
 * What it calls: server/scrambled-ip.ts.
 */
import { scrambleIp, visitorIp } from './scrambled-ip';

/** How many of an IPv6 address's eight groups name the connection; the rest name a device. */
const networkGroups = 4;

/**
 * The part of an address that stays the same for one connection. An IPv4 address stays whole. An
 * IPv6 connection gets billions of addresses that share their first four groups (a /64), so
 * counting the whole address would let one person pick a new one for every message.
 *
 * @param address - the address as Cloudflare passes it, or null
 * @returns for example "203.0.113.7" or "2001:db8:0:1", or null when there is none
 */
export function connectionOf(address: string | null): string | null {
  if (address === null || !address.includes(':')) return address;
  // Step 1: "::" stands for as many zero groups as are missing.
  const [start = '', end] = address.toLowerCase().split('::');
  const startGroups = start === '' ? [] : start.split(':');
  const endGroups = end === undefined || end === '' ? [] : end.split(':');
  const missingCount = Math.max(0, 8 - startGroups.length - endGroups.length);
  const groups = [...startGroups, ...Array<string>(missingCount).fill('0'), ...endGroups];
  // Step 2: the first four, without leading zeros, so one network is always written one way.
  return groups
    .slice(0, networkGroups)
    .map((group) => group.replace(/^0+(?=.)/, ''))
    .join(':');
}

/**
 * The value the database counts a message's connection under.
 *
 * @param request - the incoming request
 * @param secret - IP_SCRAMBLE_SECRET, or undefined when it isn't set
 * @param now - the time of the request (the month picks the key)
 * @returns 64 hex characters, or undefined when there is no address or no secret
 */
export async function formSenderKey(
  request: Request,
  secret: string | undefined,
  now: Date,
): Promise<string | undefined> {
  const scrambled = await scrambleIp(connectionOf(visitorIp(request)), secret, now);
  return scrambled?.value;
}
