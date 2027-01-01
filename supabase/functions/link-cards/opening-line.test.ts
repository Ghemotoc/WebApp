/**
 * Tests for a classic's opening line on its card (opening-line.ts; canvas Version 49).
 */
import { describe, expect, it } from 'vitest';

import { OPENING_LINE_LENGTH, openingLine } from './opening-line.ts';

describe('a classic’s opening line', () => {
  it('quotes the first sentence of the first prose paragraph, after the stave’s heading', () => {
    const chapter = 'STAVE I.\n\nMARLEY’S GHOST.\n\nMarley was dead: to begin with. There is no doubt whatever about that.';
    expect(openingLine(chapter)).toBe('Marley was dead: to begin with.');
  });

  it('takes the Markdown marks out, keeping a link’s words', () => {
    expect(openingLine('# One\n\n*It was* a [bright cold](https://example.com) day in April.')).toBe(
      'It was a bright cold day in April.',
    );
  });

  it('cuts a long first sentence at a word, under about 60 characters', () => {
    const line = openingLine(
      'It is a truth universally acknowledged, that a single man in possession of a good fortune, must be in want of a wife.',
    );
    expect(line).toBe('It is a truth universally acknowledged, that a single man…');
    expect((line ?? '').length).toBeLessThanOrEqual(OPENING_LINE_LENGTH);
  });

  it('quotes a poem’s first line, without the stanza’s number (S1-E5-20)', () => {
    const chapter = 'I  \nIn plenty and in time of need  \nWhen this fair land was young';
    expect(openingLine(chapter)).toBe('In plenty and in time of need');
  });

  it('doesn’t quote a line with a sign the card’s fonts lack (S1-E5-56)', () => {
    expect(openingLine('Follow the \u2192 to the old mill house.')).toBeNull();
  });

  it('gives nothing to quote when the chapter has no prose', () => {
    expect(openingLine('I.\n\nII.')).toBeNull();
    expect(openingLine(null)).toBeNull();
  });
});
