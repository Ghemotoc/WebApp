/** Unit tests for the CSV list of names in a language (story S1-E18-16). */
import { describe, expect, it } from 'vitest';

import { namesListText, parseNamesList } from './namesListCsv';

const love = { kind: 'tag', key: 'love', english: 'Love', romanian: 'Dragoste', isWaiting: false };

describe('namesListText', () => {
  it('writes one row for each missing name with the last column empty', () => {
    expect(namesListText([{ ...love, english: 'Love, "true"' }], 'sv')).toBe(
      '\uFEFFkind,key,English,Romanian,Swedish\r\ntag,love,"Love, ""true""",Dragoste,\r\n',
    );
  });
});

describe('parseNamesList', () => {
  it('reads the names that are filled in and leaves the empty ones', () => {
    const text =
      '\uFEFFkind,key,English,Romanian,Swedish\ntag,love,Love,Dragoste,Kärlek\nmood,sad,Sad,Trist,\n';
    expect(parseNamesList(text, 'sv')).toEqual({
      isValid: true,
      names: [{ kind: 'tag', key: 'love', name: 'Kärlek' }],
    });
  });

  it('takes both ways to write Norwegian', () => {
    const text = 'kind,key,English,Romanian,Norwegian (Bokmål)\ntag,love,Love,Dragoste,Kjærlighet';
    expect(parseNamesList(text, 'nb').isValid).toBe(true);
  });

  it('refuses a list of another language', () => {
    const text = 'kind,key,English,Romanian,Danish\ntag,love,Love,Dragoste,Kærlighed';
    expect(parseNamesList(text, 'sv')).toEqual({ isValid: false, problem: 'other_language' });
  });

  it('refuses a file with other columns and a list with no name in it', () => {
    expect(parseNamesList('title,author\nEmma,Austen', 'sv')).toEqual({
      isValid: false,
      problem: 'columns',
    });
    expect(parseNamesList(namesListText([love], 'sv'), 'sv')).toEqual({
      isValid: false,
      problem: 'no_names',
    });
  });
});
