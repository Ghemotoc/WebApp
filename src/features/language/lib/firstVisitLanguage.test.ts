/**
 * Tests for the first-visit language (LANG-3): the browser's own language when the site offers
 * it, English otherwise, and never a language from the visitor's location.
 */
import { describe, expect, it } from 'vitest';

import { firstVisitLanguage } from './firstVisitLanguage';

describe('firstVisitLanguage', () => {
  it('reads a Romanian browser in Romanian and an English one in English', () => {
    expect(firstVisitLanguage('/', ['ro-RO', 'en'], ['en', 'ro'])).toBe('ro');
    expect(firstVisitLanguage('/help', ['en-GB'], ['en', 'ro'])).toBe('en');
  });

  it('gives English when the browser prefers no language the site offers', () => {
    expect(firstVisitLanguage('/', ['fr-FR', 'de'], ['en', 'ro'])).toBe('en');
    expect(firstVisitLanguage('/', [], ['en', 'ro'])).toBe('en');
  });

  it('takes the first preferred language the site offers', () => {
    expect(firstVisitLanguage('/', ['fr', 'ro', 'en'], ['en', 'ro'])).toBe('ro');
  });

  it('gives a Nordic language only once staff opened it, Norwegian included', () => {
    expect(firstVisitLanguage('/', ['sv-SE'], ['en', 'ro'])).toBe('en');
    expect(firstVisitLanguage('/', ['sv-SE'], ['en', 'ro', 'sv'])).toBe('sv');
    expect(firstVisitLanguage('/', ['no'], ['en', 'ro', 'nb'])).toBe('nb');
  });

  it('reads Spanish and Portuguese the same for every country (S1-E18-01)', () => {
    const open = ['en', 'ro', 'es', 'pt'] as const;
    expect(firstVisitLanguage('/', ['es-MX', 'en-US'], open)).toBe('es');
    expect(firstVisitLanguage('/', ['pt-BR', 'en-US'], open)).toBe('pt');
  });

  it('leaves an address that names its own language to the page', () => {
    expect(firstVisitLanguage('/ro/help', ['en-GB'], ['en', 'ro'])).toBeNull();
    expect(firstVisitLanguage('/sv', ['ro'], ['en', 'ro', 'sv'])).toBeNull();
  });
});
