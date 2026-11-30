/**
 * The language field's small rules (bundle RTL-2): searching about 7,900 languages, finding the
 * one a text names, and the suggestions for the empty field.
 */
import { describe, expect, it } from 'vitest';

import { worldLanguageChoices } from '@/lib/world-languages';

import {
  findLanguage,
  LISTED_MATCH_LIMIT,
  matchingLanguages,
  searchIndex,
  suggestedLanguages,
} from './languagePickerChoices';

const english = worldLanguageChoices('en');
const index = searchIndex(english);

describe('matchingLanguages', () => {
  it('lists a name that starts with the text before one that only contains it', () => {
    const { listed } = matchingLanguages(index, 'rom');
    const codes = listed.map((choice) => choice.code);
    expect(codes.indexOf('ro')).toBeLessThan(codes.indexOf('rup'));
  });

  it('ignores accents and capitals', () => {
    const romanian = matchingLanguages(searchIndex(worldLanguageChoices('ro')), 'ROMANA');
    expect(romanian.listed.map((choice) => choice.code)).toContain('ro');
  });

  it('caps the list but counts every match', () => {
    const { listed, matchCount } = matchingLanguages(index, 'e');
    expect(listed).toHaveLength(LISTED_MATCH_LIMIT);
    expect(matchCount).toBeGreaterThan(LISTED_MATCH_LIMIT);
  });

  it('finds nothing for empty text', () => {
    expect(matchingLanguages(index, '  ')).toEqual({ listed: [], matchCount: 0 });
  });
});

describe('findLanguage', () => {
  it('names a language by its whole label or its code, and nothing else', () => {
    expect(findLanguage('Venetian (vec)', english)).toBe('vec');
    expect(findLanguage('VEC', english)).toBe('vec');
    expect(findLanguage('Venet', english)).toBeNull();
    expect(findLanguage('xyz', english)).toBeNull();
  });
});

describe('suggestedLanguages', () => {
  it('keeps the order of use, leaves out the chosen language and codes the field lacks', () => {
    const suggestions = suggestedLanguages(english, ['ro', 'en', 'qqq', 'sv'], 'en');
    expect(suggestions.map((choice) => choice.code)).toEqual(['ro', 'sv']);
  });
});
