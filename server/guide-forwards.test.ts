/**
 * Unit tests for the 301 forwards from the moved first-story help pages (story GUIDES-6).
 */
import { describe, expect, it } from 'vitest';

import { movedHelpPageForward } from './guide-forwards';

describe('movedHelpPageForward', () => {
  it('forwards a moved help page with a 301 to its guide, at the same place, keeping the query', () => {
    const answer = movedHelpPageForward(
      new Request('https://example.test/ro/en/help/first-story-1-first-chapter?ref=share'),
    );
    expect(answer?.status).toBe(301);
    expect(answer?.headers.get('Location')).toBe(
      '/ro/en/guides/start/your-first-chapter?ref=share',
    );
  });

  it('leaves every other address alone', () => {
    expect(
      movedHelpPageForward(new Request('https://example.test/help/writers-rights')),
    ).toBeNull();
  });
});
