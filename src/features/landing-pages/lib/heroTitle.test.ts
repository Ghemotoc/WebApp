/**
 * Unit tests for the hero title's two sentences (LANDING-FIX-1a, finding F7).
 */
import { describe, expect, it } from 'vitest';

import { isAccentOwnSentence } from './heroTitle';

describe('a hero title and its raspberry line', () => {
  it('starts a new sentence after a title that ends with a full stop', () => {
    expect(isAccentOwnSentence('Write stories online, one chapter at a time.')).toBe(true);
    expect(isAccentOwnSentence('Ready to write? ')).toBe(true);
  });

  it('carries on the same sentence after a title without one', () => {
    expect(isAccentOwnSentence('Write stories online, one chapter at a time')).toBe(false);
    expect(isAccentOwnSentence('Writing month')).toBe(false);
  });
});
