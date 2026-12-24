/**
 * Tests for the list of languages that have pages (story S1-E18-02): read once in ten minutes, and
 * never a reason for a page to fail. Who runs it: `npm test`.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { openLanguagesOf } from './open-languages';

/** Answers website_places() with one open market in the given languages, and counts the reads. */
function answerWith(...languages: string[]) {
  const market = { code: 'RO', main_language: 'ro', languages, listed_languages: languages };
  const read = vi.fn(async () => Response.json([market]));
  vi.stubGlobal('fetch', read);
  return read;
}

/** A database of the test's own, so one test's kept answer never reaches another. */
function databaseNamed(name: string) {
  return { supabaseUrl: `https://${name}.example.test`, anonKey: 'public' };
}

const elevenMinutes = 11 * 60 * 1000;

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe('openLanguagesOf', () => {
  it('names English first, then Romanian and every open language', async () => {
    answerWith('ro', 'en', 'sv');
    expect([...(await openLanguagesOf(databaseNamed('names'), 0))].sort()).toEqual([
      'en',
      'ro',
      'sv',
    ]);
    expect((await openLanguagesOf(databaseNamed('names'), 0))[0]).toBe('en');
  });

  it('asks once in ten minutes, then again', async () => {
    const read = answerWith('ro', 'en');
    await openLanguagesOf(databaseNamed('kept'), 0);
    await openLanguagesOf(databaseNamed('kept'), 1000);
    expect(read).toHaveBeenCalledTimes(1);
    await openLanguagesOf(databaseNamed('kept'), elevenMinutes);
    expect(read).toHaveBeenCalledTimes(2);
  });

  it('keeps the last known list, or English and Romanian, when the database doesn’t answer', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    answerWith('ro', 'en', 'sv');
    await openLanguagesOf(databaseNamed('silent'), 0);
    vi.stubGlobal('fetch', async () => {
      throw new Error('no answer');
    });
    expect(await openLanguagesOf(databaseNamed('silent'), elevenMinutes)).toContain('sv');
    expect(await openLanguagesOf(databaseNamed('never-read'), 0)).toEqual(['en', 'ro']);
  });
});
