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

  it('stays for a language with no app pages of its own', () => {
    expect(arrivalStep('en', 'sv', ['en', 'ro', 'sv'])).toEqual({ kind: 'stay' });
    expect(arrivalStep('sv', 'en', ['en', 'ro', 'sv'])).toEqual({ kind: 'stay' });
  });
});
