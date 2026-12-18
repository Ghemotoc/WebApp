/**
 * Tests for a visitor's acceptance of the historical-document wording (story HISTDOC-1, board B25;
 * src/lib/visitorHistorical.ts).
 * Who runs it: `npm test`. What it proves: nothing is sent before the visitor accepts, the header
 * goes with every request after it, and the acceptance lasts only for this visit (sessionStorage,
 * never localStorage: nothing is kept about a visitor, GDPR art. 9).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  fetchWithVisitorHistorical,
  hasVisitorSaidHistorical,
  rememberVisitorSaidHistorical,
  resetVisitorHistoricalForTests,
  VISITOR_HISTORICAL_STORAGE_KEY,
} from './visitorHistorical';

/** A stand-in for fetch that records the headers it was given. */
function recordingSend() {
  return vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
    void init;
    return Promise.resolve(new Response('{}'));
  });
}

afterEach(() => {
  sessionStorage.removeItem(VISITOR_HISTORICAL_STORAGE_KEY);
  resetVisitorHistoricalForTests();
});

describe('a visitor’s acceptance of the historical-document wording', () => {
  it('sends no header before the visitor accepts', async () => {
    const send = recordingSend();
    await fetchWithVisitorHistorical('https://example.test/rpc', { headers: { a: 'b' } }, send);
    const headers = new Headers(send.mock.calls[0]?.[1]?.headers);
    expect(headers.get('X-Visitor-Historical')).toBeNull();
    expect(headers.get('a')).toBe('b');
    expect(hasVisitorSaidHistorical()).toBe(false);
  });

  it('keeps the acceptance for this visit only and sends it with every request after', async () => {
    expect(rememberVisitorSaidHistorical()).toBe(true);
    expect(sessionStorage.getItem(VISITOR_HISTORICAL_STORAGE_KEY)).toBe('yes');
    expect(localStorage.getItem(VISITOR_HISTORICAL_STORAGE_KEY)).toBeNull();
    const send = recordingSend();
    await fetchWithVisitorHistorical('https://example.test/rpc', undefined, send);
    expect(new Headers(send.mock.calls[0]?.[1]?.headers).get('X-Visitor-Historical')).toBe('yes');
  });

  it('still sends the acceptance for this page when the browser blocks storage', async () => {
    const setItem = vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('blocked');
    });
    expect(rememberVisitorSaidHistorical()).toBe(false);
    setItem.mockRestore();
    const send = recordingSend();
    await fetchWithVisitorHistorical('https://example.test/rpc', undefined, send);
    expect(new Headers(send.mock.calls[0]?.[1]?.headers).get('X-Visitor-Historical')).toBe('yes');
  });
});
