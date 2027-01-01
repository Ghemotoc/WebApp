/**
 * Tests for the addresses and the words of the names' pages (S1-E3-28): the server and the screen
 * both use them, so what Google reads and what a person sees can't differ.
 */
import { describe, expect, it } from 'vitest';

import {
  characterNamesPath,
  letterOfSlug,
  namesLanguageWords,
  namesMainWords,
  namesReadOf,
  parseCharacterNamesPath,
} from './characterNames';
import { interfaceLanguages } from '@/schemas/interfaceLanguages';

/** How the database names Swedish on an English page. */
const swedish = { names: 'Swedish names', first_many: 'Swedish first names' };

/** The first page of a letter's list. */
const letterT = { letter: 't', page: 1, isWorthListing: true, hasMeanings: true };

describe("the addresses of the names' pages", () => {
  it('reads the language, the letter and the page, and writes the same address back', () => {
    const addresses = [
      '/character-names',
      '/character-names/swedish',
      '/character-names/swedish/a-ring',
      '/character-names/swedish/t/3',
      '/character-names/japanese/2',
    ];
    for (const address of addresses) {
      const read = parseCharacterNamesPath(address);
      expect(read, address).not.toBeNull();
      if (read !== null) expect(characterNamesPath(read)).toBe(address);
    }
    expect(parseCharacterNamesPath('/character-names/swedish/t/3')).toEqual({
      languageSlug: 'swedish',
      letter: 't',
      page: 3,
    });
  });

  it('refuses a second address for a first page and anything that is no list', () => {
    for (const address of [
      '/character-names/swedish/t/1',
      '/character-names/swedish/t/03',
      '/character-names/Swedish',
      '/character-names/swedish/t/2/more',
      '/character-namesake',
    ]) {
      expect(parseCharacterNamesPath(address), address).toBeNull();
    }
  });

  it('shows the letter behind an address, also one that an address cannot hold', () => {
    expect(letterOfSlug('t')).toBe('T');
    expect(letterOfSlug('a-ring')).toBe('Å');
    expect(letterOfSlug('s-comma')).toBe('Ș');
    expect(letterOfSlug('other')).toBe('#');
  });

  it('asks for a whole page at a language and for a list at a letter', () => {
    const language = namesReadOf({ languageSlug: 'swedish', letter: '', page: 1 }, 'ro');
    expect(language.target).toBe('rpc/character_names_page');
    const letter = namesReadOf({ languageSlug: 'swedish', letter: 't', page: 2 }, 'ro');
    expect(letter.target).toBe('rpc/character_names_list');
    expect(letter.body).toEqual({
      wanted_kind: 'first',
      wanted_language: 'ro',
      name_language: 'swedish',
      name_letter: 't',
      page_number: 2,
    });
  });
});

describe("the words of the names' pages", () => {
  it('counts the languages with the right Romanian plural', () => {
    expect(namesMainWords('ro', { languageCount: 3, hasMeanings: true }).description).toContain(
      '3 limbi',
    );
    expect(namesMainWords('ro', { languageCount: 89, hasMeanings: true }).description).toContain(
      '89 de limbi',
    );
    expect(namesMainWords('ro', { languageCount: 3, hasMeanings: false }).description).toContain(
      '3 limbi',
    );
  });

  it('promises meanings in a letter title only when enough names have one', () => {
    expect(namesLanguageWords('en', swedish, letterT).title).toBe(
      'Swedish names that start with T, with meanings',
    );
    expect(namesLanguageWords('en', swedish, { ...letterT, isWorthListing: false }).title).toBe(
      'Swedish names that start with T',
    );
  });

  it('says nothing about meanings, in any language, while no name has one', () => {
    const aboutMeanings = /meaning|semnifica|betyd|bedeut|sens|signifi/i;
    for (const language of interfaceLanguages) {
      const pages = [
        namesMainWords(language, { languageCount: 89, hasMeanings: false }),
        ...['', 't'].map((letter) =>
          namesLanguageWords(language, swedish, {
            letter,
            page: 1,
            isWorthListing: false,
            hasMeanings: false,
          }),
        ),
      ];
      for (const words of pages) expect(Object.values(words).join(' ')).not.toMatch(aboutMeanings);
    }
  });

  it('never gives two pages the same title', () => {
    const lists = [letterT, { ...letterT, page: 2 }, { ...letterT, letter: 'a' }];
    const titles = [swedish, {}].flatMap((named) =>
      lists.map((list) => namesLanguageWords('en', named, list).title),
    );
    expect(new Set(titles).size).toBe(titles.length);
  });
});
