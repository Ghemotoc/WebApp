/**
 * Unit tests for reading a search's meaning (SEARCH-2d): the vector comes back as the text
 * browse_stories() takes, and anything else means searching by words alone.
 */
import { describe, expect, it } from 'vitest';

import { fetchSearchMeaning } from './searchMeaning';

/** A fetch that answers one response, and remembers the address it was asked. */
function answering(response: Response | Error) {
  const asked: string[] = [];
  const fetcher = ((address: string) => {
    asked.push(address);
    return response instanceof Error ? Promise.reject(response) : Promise.resolve(response);
  }) as typeof fetch;
  return { fetcher, asked };
}

describe('fetchSearchMeaning', () => {
  it('answers the vector as a JSON array in text, asking with the words encoded', async () => {
    const { fetcher, asked } = answering(Response.json({ meaning: [0.25, -0.5, 1] }));
    expect(await fetchSearchMeaning('sea & salt', fetcher)).toBe('[0.25,-0.5,1]');
    expect(asked).toEqual(['/api/search?q=sea%20%26%20salt']);
  });

  it('answers null when meaning search is not set up (204)', async () => {
    const { fetcher } = answering(new Response(null, { status: 204 }));
    expect(await fetchSearchMeaning('salt', fetcher)).toBeNull();
  });

  it('answers null when the answer is not a list of numbers', async () => {
    const { fetcher } = answering(Response.json({ meaning: ['a', 'b'] }));
    expect(await fetchSearchMeaning('salt', fetcher)).toBeNull();
  });

  it('answers null when the network fails or the wait runs out', async () => {
    const { fetcher } = answering(new DOMException('The operation timed out.', 'TimeoutError'));
    expect(await fetchSearchMeaning('salt', fetcher)).toBeNull();
    const offline = answering(new TypeError('Failed to fetch'));
    expect(await fetchSearchMeaning('salt', offline.fetcher)).toBeNull();
  });
});
