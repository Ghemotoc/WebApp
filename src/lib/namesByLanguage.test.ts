/** Unit tests for the names of genres, moods and tags by language (story S1-E18-16). */
import { describe, expect, it } from 'vitest';

import { nameInLanguage, namesFrom } from './namesByLanguage';

const sad = { en: 'Sad', ro: 'Trist', sv: 'Sorglig' };

describe('nameInLanguage', () => {
  it('shows the name in the reader’s language', () => {
    expect(nameInLanguage(sad, 'sv')).toBe('Sorglig');
    expect(nameInLanguage(sad, 'ro')).toBe('Trist');
  });

  it('takes the base language for a regional code', () => {
    expect(nameInLanguage(sad, 'sv-SE')).toBe('Sorglig');
  });

  it('shows English when a language has no name yet', () => {
    expect(nameInLanguage(sad, 'de')).toBe('Sad');
  });
});

describe('namesFrom', () => {
  it('keeps text values only and takes anything else for no names', () => {
    expect(namesFrom({ sv: 'Kärlek', de: 4 })).toEqual({ sv: 'Kärlek' });
    expect(namesFrom(undefined)).toEqual({});
    expect(namesFrom(['Kärlek'])).toEqual({});
  });
});
