/**
 * Tests for keptSketch (KEEPIT-1): plain typing becomes safe chapter text, and the sketch waits in
 * the browser only until the sign-up sends it, or 30 days.
 */
import { describe, expect, it } from 'vitest';

import {
  forgetKeptSketch,
  KEPT_SKETCH_KEY,
  keepSketch,
  plainTextToChapterMarkdown,
  readKeptSketch,
} from './keptSketch';

/** A storage that lives only in the test. */
function memoryStorage(): Storage {
  const values = new Map<string, string>();
  return {
    get length() {
      return values.size;
    },
    clear: () => values.clear(),
    getItem: (key) => values.get(key) ?? null,
    key: (index) => [...values.keys()][index] ?? null,
    removeItem: (key) => void values.delete(key),
    setItem: (key, value) => void values.set(key, value),
  };
}

describe('plainTextToChapterMarkdown', () => {
  it('makes each typed line a paragraph and drops empty lines', () => {
    expect(plainTextToChapterMarkdown('First line\n\n\nSecond line\r\nThird')).toBe(
      'First line\n\nSecond line\n\nThird',
    );
  });

  it('keeps formatting characters as plain text, so nothing turns into HTML or bold', () => {
    expect(plainTextToChapterMarkdown('*Hello* <b>there</b> [link](x)')).toBe(
      '\\*Hello\\* \\<b\\>there\\</b\\> \\[link\\](x)',
    );
  });

  it('keeps a line that starts like a list as plain text', () => {
    expect(plainTextToChapterMarkdown('- not a list\n1. not a number')).toBe(
      '\\- not a list\n\n1\\. not a number',
    );
  });

  it('turns "NAME: words" into a speech in a play, and only in a play', () => {
    expect(plainTextToChapterMarkdown('MARA: Where were you?', 'play')).toBe(
      '**MARA:** Where were you?',
    );
    expect(plainTextToChapterMarkdown('MARA: Where were you?', 'prose')).toBe(
      'MARA: Where were you?',
    );
  });

  it('leaves a long sentence with a colon as an ordinary line in a play', () => {
    expect(plainTextToChapterMarkdown('The night we finally left home: rain.', 'play')).toBe(
      'The night we finally left home: rain.',
    );
  });
});

describe('keepSketch and readKeptSketch', () => {
  it('keeps a sketch with words in it and reads it back', () => {
    const storage = memoryStorage();
    expect(keepSketch({ title: '  A   title ', text: 'Words.', layout: 'poem' }, storage)).toBe(
      true,
    );
    expect(readKeptSketch(storage)).toEqual({ title: 'A title', body: 'Words.', layout: 'poem' });
  });

  it('keeps nothing when nothing was typed', () => {
    const storage = memoryStorage();
    expect(keepSketch({ title: ' ', text: '\n', layout: 'prose' }, storage)).toBe(false);
    expect(storage.getItem(KEPT_SKETCH_KEY)).toBeNull();
  });

  it('forgets a sketch older than 30 days', () => {
    const storage = memoryStorage();
    keepSketch({ title: 'Old', text: '', layout: 'prose' }, storage);
    const later = Date.now() + 31 * 24 * 60 * 60 * 1000;
    expect(readKeptSketch(storage, later)).toBeNull();
  });

  it('reads nothing from a broken or unknown value', () => {
    const storage = memoryStorage();
    storage.setItem(KEPT_SKETCH_KEY, 'not json');
    expect(readKeptSketch(storage)).toBeNull();
    storage.setItem(
      KEPT_SKETCH_KEY,
      JSON.stringify({ title: 'x', body: 'y', layout: 'opera', keptAt: Date.now() }),
    );
    expect(readKeptSketch(storage)).toBeNull();
  });

  it('forgets the sketch once the sign-up has sent it', () => {
    const storage = memoryStorage();
    keepSketch({ title: 'Sent', text: 'Words.', layout: 'prose' }, storage);
    forgetKeptSketch(storage);
    expect(readKeptSketch(storage)).toBeNull();
  });

  it('goes on quietly where there is no storage', () => {
    expect(keepSketch({ title: 'x', text: 'y', layout: 'prose' }, null)).toBe(false);
    expect(readKeptSketch(null)).toBeNull();
    expect(() => forgetKeptSketch(null)).not.toThrow();
  });
});
