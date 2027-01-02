/**
 * Tests for looking a pressed word up (story S1-E4-18a), with the real word files.
 */
import { readFile } from 'node:fs/promises';
import { gunzipSync } from 'node:zlib';

import { describe, expect, it } from 'vitest';

import { dictionaryBlockName, type DictionaryBlock } from '../src/lib/dictionary-block';

import { heldBackMeanings } from './held-back-words';
import { handleWordMeaning, lookUpWord, plainWord, type ReadBlock } from './word-meaning';

const readBlock: ReadBlock = (name) => readFile(`public/dictionary/en/${name}.bin`);

/** A request as the card sends it. */
function ask(body: string): Request {
  return new Request('http://localhost/api/word-meaning', { method: 'POST', body });
}

describe('looking a word up', () => {
  it('answers with at most three meanings', async () => {
    const answer = await lookUpWord('run', readBlock);
    expect(answer.word).toBe('run');
    expect(answer.groups.flatMap((group) => group.meanings)).toHaveLength(3);
    expect(answer.groups.map((group) => group.kind)).toContain('verb');
  });

  it('shows the base word of an irregular form and of a regular one', async () => {
    await expect(lookUpWord('ran', readBlock)).resolves.toMatchObject({ word: 'run' });
    await expect(lookUpWord('wakes', readBlock)).resolves.toMatchObject({ word: 'wake' });
    await expect(lookUpWord('mice', readBlock)).resolves.toMatchObject({ word: 'mouse' });
  });

  it('does not take the end off a word that only looks like a plural', async () => {
    await expect(lookUpWord('his', readBlock)).resolves.toMatchObject({ word: null });
  });

  it('cuts punctuation and quotation marks, and takes a possessive off', async () => {
    expect(plainWord('“lighthouse,”')).toBe('lighthouse');
    expect(plainWord('‘don’t’')).toBe("don't");
    await expect(lookUpWord("lighthouse's", readBlock)).resolves.toMatchObject({
      word: 'lighthouse',
    });
  });

  it('never answers a word in small letters with a name', async () => {
    await expect(lookUpWord('rome', readBlock)).resolves.toEqual({ word: null, groups: [] });
    await expect(lookUpWord('Rome', readBlock)).resolves.toMatchObject({ word: 'Rome' });
  });

  it('says it has no word for a made-up one', async () => {
    await expect(lookUpWord('zzzxqv', readBlock)).resolves.toEqual({ word: null, groups: [] });
    // An ordinary word that objects also have as a property.
    await expect(lookUpWord('constructor', readBlock)).resolves.toMatchObject({
      word: 'constructor',
    });
  });
});

describe('what stays out (Nora, 2 Jan 2027)', () => {
  /** Every meaning the card shows for a word, as one text. */
  async function shownFor(word: string): Promise<string> {
    const answer = await lookUpWord(word, readBlock);
    return answer.groups.flatMap((group) => group.meanings).join(' | ');
  }

  it('shows only everyday meanings of "come", "scarf" and "taco"', async () => {
    await expect(shownFor('come')).resolves.not.toContain('spermatozoa');
    await expect(shownFor('scarf')).resolves.not.toContain('masturbate');
    await expect(shownFor('taco')).resolves.not.toContain('slur');
    for (const word of ['come', 'scarf', 'taco'])
      await expect(shownFor(word)).resolves.not.toBe('');
  });

  it('has no definition for "gypsy", its plural or "Mickey"', async () => {
    for (const word of ['gypsy', 'Gypsies', 'Mickey']) {
      await expect(lookUpWord(word, readBlock)).resolves.toEqual({ word: null, groups: [] });
    }
  });

  it('still says that a slur is offensive', async () => {
    await expect(shownFor('faggot')).resolves.toContain('offensive');
  });

  it('names meanings the word files really hold, so a new edition cannot bring one back', async () => {
    for (const [word, kind, start] of heldBackMeanings) {
      const bytes = await readBlock(dictionaryBlockName(word));
      const block = JSON.parse(gunzipSync(bytes).toString('utf8')) as DictionaryBlock;
      const held = (block[word]?.e ?? []).filter((entry) => entry[1] === kind);
      const meanings = held.flatMap((entry) => entry[2]);
      expect(
        meanings.some((meaning) => meaning.startsWith(start)),
        word,
      ).toBe(true);
    }
  });
});

describe('the request', () => {
  it('is answered and never kept', async () => {
    const response = await handleWordMeaning(ask('{"language":"en","word":"wake"}'), readBlock);
    expect(response.status).toBe(200);
    expect(response.headers.get('Cache-Control')).toBe('no-store');
  });

  it('is refused when it is not one word question', async () => {
    for (const body of ['nonsense', '{}', '{"language":"ro","word":"a"}', `"${'x'.repeat(600)}"`]) {
      expect((await handleWordMeaning(ask(body), readBlock)).status).toBe(400);
    }
    const extra = '{"language":"en","word":"a","sentence":"b"}';
    expect((await handleWordMeaning(ask(extra), readBlock)).status).toBe(400);
  });
});
