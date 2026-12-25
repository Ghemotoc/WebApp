/**
 * Tests for the linked project's address rule (story S1-E17-04).
 */
import { describe, expect, it } from 'vitest';

import { fullWebAddress, isLinkableAddress } from './linkedProject';

describe('a linked project address (S1-E17-04)', () => {
  it('accepts http and https addresses', () => {
    expect(isLinkableAddress('https://example.com/board')).toBe(true);
    expect(isLinkableAddress('http://example.com')).toBe(true);
  });

  it('accepts no address, which removes the link', () => {
    expect(isLinkableAddress('')).toBe(true);
  });

  it('refuses other kinds of address and half-typed ones', () => {
    expect(isLinkableAddress('javascript:alert(1)')).toBe(false);
    expect(isLinkableAddress('ftp://example.com')).toBe(false);
    expect(isLinkableAddress('example.com')).toBe(false);
    expect(isLinkableAddress('https://example .com')).toBe(false);
  });
});

describe('fullWebAddress (S1-E17-36)', () => {
  it('an address typed without its start gets https:// in front', () => {
    expect(fullWebAddress(' example.com/board ')).toBe('https://example.com/board');
    expect(fullWebAddress('www.example.co.uk')).toBe('https://www.example.co.uk');
  });

  it('a full address stays as typed', () => {
    expect(fullWebAddress('http://example.com')).toBe('http://example.com');
    expect(fullWebAddress('')).toBe('');
  });

  it('another kind of address is still refused', () => {
    for (const typed of ['javascript:alert(1)', 'mailto:lia@example.com', 'my board']) {
      expect(isLinkableAddress(fullWebAddress(typed))).toBe(false);
    }
  });
});
