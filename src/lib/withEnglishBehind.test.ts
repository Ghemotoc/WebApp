/**
 * Tests for a translation laid over the English texts (stories S1-E18-03 and S1-E18-02).
 * Who runs it: `npm test`.
 */
import { describe, expect, it } from 'vitest';

import { withEnglishBehind } from './withEnglishBehind';

describe('withEnglishBehind', () => {
  const english = { title: 'Read', filters: { genre: 'Genre', mood: 'Mood' } };

  it('keeps the translation and fills what it lacks with English, inside groups too', () => {
    expect(withEnglishBehind({ filters: { genre: 'Genrer' } }, english)).toEqual({
      title: 'Read',
      filters: { genre: 'Genrer', mood: 'Mood' },
    });
  });

  it('leaves the English texts as they were', () => {
    withEnglishBehind({ title: 'Läs' }, english);
    expect(english.title).toBe('Read');
  });
});
