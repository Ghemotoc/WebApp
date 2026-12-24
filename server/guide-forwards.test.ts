/**
 * Unit tests for the 301 forwards from the moved first-story help pages (story GUIDES-6)
 * and from the guide that joined another one (S1-E11-69).
 */
import { describe, expect, it } from 'vitest';

import { movedPageForward } from './guide-forwards';

describe('movedPageForward', () => {
  it('forwards a moved help page with a 301 to its guide, at the same place, keeping the query', () => {
    const answer = movedPageForward(
      new Request('https://example.test/ro/en/help/first-story-1-first-chapter?ref=share'),
    );
    expect(answer?.status).toBe(301);
    expect(answer?.headers.get('Location')).toBe(
      '/ro/en/guides/start/your-first-chapter?ref=share',
    );
  });

  it('forwards the short show-then-tell guide with a 301 to the full guide', () => {
    const answer = movedPageForward(
      new Request('https://example.test/sv/guides/start/show-then-tell?ref=share'),
    );
    expect(answer?.status).toBe(301);
    expect(answer?.headers.get('Location')).toBe(
      '/sv/guides/scenes-and-structure/show-and-tell?ref=share',
    );
  });

  it('leaves every other address alone', () => {
    expect(movedPageForward(new Request('https://example.test/help/writers-rights'))).toBeNull();
  });
});
