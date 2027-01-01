/**
 * Tests for sending the connection's signed country with every request (bundle COUNTRY-1) and for
 * asking for a fresh one when a chapter came back empty (S1-E5-51).
 */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import {
  fetchWithViewerCountry,
  freshViewerCountry,
  resetViewerCountryForTests,
  viewerCountryToken,
} from './viewerCountry';

/** A fetch that records the headers it was given. */
function recordingFetch() {
  const seen: Headers[] = [];
  const send = vi.fn((_input: RequestInfo | URL, init?: RequestInit) => {
    seen.push(new Headers(init?.headers));
    return Promise.resolve(new Response('{}'));
  });
  return { send, seen };
}

describe('the viewer country header', () => {
  afterEach(() => resetViewerCountryForTests());

  it('adds the signed country to a request when there is a token', async () => {
    resetViewerCountryForTests('v1.MD.1.abc');
    const { send, seen } = recordingFetch();
    await fetchWithViewerCountry('https://example.test/rest', { headers: { apikey: 'k' } }, send);
    expect(seen[0]?.get('X-Viewer-Country')).toBe('v1.MD.1.abc');
    expect(seen[0]?.get('apikey')).toBe('k');
  });

  it('sends the request unchanged when the country is not known', async () => {
    resetViewerCountryForTests(null);
    const { send, seen } = recordingFetch();
    await fetchWithViewerCountry('https://example.test/rest', undefined, send);
    expect(seen[0]?.has('X-Viewer-Country')).toBe(false);
  });
});

describe('a fresh country', () => {
  const fetchMock = vi.fn();

  beforeEach(() => {
    vi.useFakeTimers();
    fetchMock.mockReset();
    vi.stubGlobal('fetch', fetchMock);
  });
  afterEach(() => {
    vi.useRealTimers();
    vi.unstubAllGlobals();
    resetViewerCountryForTests();
  });

  /** What /api/signup-context answers for a country. */
  const countryAnswer = (token: string | null) => new Response(JSON.stringify({ token }));

  it('replaces the one there was, so a token that got too old is not sent again', async () => {
    resetViewerCountryForTests('v1.SE.1.old');
    fetchMock.mockResolvedValue(countryAnswer('v1.SE.2.new'));
    await expect(freshViewerCountry()).resolves.toBe(true);
    await expect(viewerCountryToken()).resolves.toBe('v1.SE.2.new');
  });

  it('an ask that fails or brings no country keeps the one there was', async () => {
    resetViewerCountryForTests('v1.SE.1.old');
    fetchMock.mockRejectedValueOnce(new TypeError('offline'));
    await expect(freshViewerCountry()).resolves.toBe(false);
    fetchMock.mockResolvedValueOnce(countryAnswer(null));
    await expect(freshViewerCountry()).resolves.toBe(false);
    await expect(viewerCountryToken()).resolves.toBe('v1.SE.1.old');
  });

  it('is waited for five seconds at most, and still kept when it comes later', async () => {
    let answer: (response: Response) => void = () => undefined;
    fetchMock.mockReturnValue(
      new Promise<Response>((resolve) => {
        answer = resolve;
      }),
    );
    const fresh = freshViewerCountry();
    await vi.advanceTimersByTimeAsync(5000);
    await expect(fresh).resolves.toBe(false);
    answer(countryAnswer('v1.SE.3.late'));
    await vi.advanceTimersByTimeAsync(0);
    await expect(viewerCountryToken()).resolves.toBe('v1.SE.3.late');
  });
});
