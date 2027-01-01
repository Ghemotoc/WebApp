/**
 * Tests for where a writing prompt's links go (S1-E11-107).
 */
import { describe, expect, it } from 'vitest';

import { promptPlacePath, promptWritePath } from './promptAddresses';

const promptId = '3f2b8c1e-9a4d-4e7b-8c2a-1d5e6f7a8b9c';

describe('a prompt’s addresses', () => {
  it('names the prompt’s place on the page', () => {
    expect(promptPlacePath(promptId)).toBe(`/prompts/earlier#${promptId}`);
  });

  it('opens a new story with the prompt for a member', () => {
    expect(promptWritePath(promptId, true)).toBe(`/write/new?prompt=${promptId}`);
  });

  it('sends a visitor to sign up first, and then to the same new story', () => {
    const address = new URL(promptWritePath(promptId, false), 'https://example.test');
    expect(address.pathname).toBe('/sign-up');
    expect(address.searchParams.get('next')).toBe(`/write/new?prompt=${promptId}`);
  });
});
