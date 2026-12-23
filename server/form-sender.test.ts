/**
 * Unit tests for the value a public form counts a connection under (story S1-E10-19).
 * Who runs it: `npm test`. The addresses are from the ranges kept for examples (RFC 5737, 3849).
 */
import { describe, expect, it } from 'vitest';

import { connectionOf, formSenderKey } from './form-sender';

const now = new Date('2026-12-23T01:00:00Z');

/** A request that came through Cloudflare from an address, or with none. */
function requestFrom(address?: string): Request {
  return new Request('http://localhost/api/contact', {
    headers: address === undefined ? {} : { 'CF-Connecting-IP': address },
  });
}

describe('the connection of an address', () => {
  it('keeps an IPv4 address whole', () => {
    expect(connectionOf('203.0.113.7')).toBe('203.0.113.7');
  });

  it('gives every IPv6 address of one network the same value, however it is written', () => {
    expect(connectionOf('2001:db8:0:1:aaaa:bbbb:cccc:dddd')).toBe('2001:db8:0:1');
    expect(connectionOf('2001:0DB8:0000:0001::5')).toBe('2001:db8:0:1');
    expect(connectionOf('2001:db8::5')).toBe('2001:db8:0:0');
  });

  it('has nothing to say without an address', () => {
    expect(connectionOf(null)).toBeNull();
  });
});

describe('the value the database counts', () => {
  it('is the same for one connection, different for another, and never shows the address', async () => {
    const first = await formSenderKey(requestFrom('203.0.113.7'), 'secret', now);
    expect(first).toMatch(/^[0-9a-f]{64}$/);
    expect(await formSenderKey(requestFrom('203.0.113.7'), 'secret', now)).toBe(first);
    expect(await formSenderKey(requestFrom('203.0.113.8'), 'secret', now)).not.toBe(first);
  });

  it('is left out without the secret or without an address', async () => {
    expect(await formSenderKey(requestFrom('203.0.113.7'), undefined, now)).toBeUndefined();
    expect(await formSenderKey(requestFrom(), 'secret', now)).toBeUndefined();
  });
});
