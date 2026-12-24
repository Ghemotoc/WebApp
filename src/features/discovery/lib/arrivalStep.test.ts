/**
 * Tests for the arrival step of an app page (LANG-2, LANG-3).
 */
import { describe, expect, it } from 'vitest';

import { arrivalStep } from './arrivalStep';

describe('arrivalStep', () => {
  it('stays when the address and the interface already agree', () => {
    expect(arrivalStep('en', 'en', ['en', 'ro'])).toEqual({ kind: 'stay' });
    expect(arrivalStep('ro', 'ro', ['en', 'ro'])).toEqual({ kind: 'stay' });
  });

  it('gives the interface the language a "/ro" address names', () => {
    expect(arrivalStep('ro', 'en', ['en', 'ro'])).toEqual({ kind: 'adopt', language: 'ro' });
  });

  it('moves a Romanian reader at a plain address to the Romanian page', () => {
    expect(arrivalStep('en', 'ro', ['en', 'ro'])).toEqual({ kind: 'move', language: 'ro' });
  });

  it('does the same for every language staff opened (S1-E18-02)', () => {
    const open = ['en', 'ro', 'sv'];
    expect(arrivalStep('en', 'sv', open)).toEqual({ kind: 'move', language: 'sv' });
    expect(arrivalStep('sv', 'en', open)).toEqual({ kind: 'adopt', language: 'sv' });
  });

  it('stays for a language that is still closed', () => {
    expect(arrivalStep('en', 'sv', ['en', 'ro'])).toEqual({ kind: 'stay' });
    expect(arrivalStep('sv', 'en', ['en', 'ro'])).toEqual({ kind: 'stay' });
  });
});
