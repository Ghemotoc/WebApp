/**
 * Tests for signatureLines (bundle LANDING-FIX-1b): how the line-by-line fields of the
 * noticeboard, the hero's facts and the three-ways block become facts, pins and a highlight.
 * Calls: parseFacts, parsePins and splitHighlight.
 */
import { describe, expect, it } from 'vitest';

import { parseFacts, parsePins, splitHighlight } from './signatureLines';

describe('parseFacts', () => {
  it('splits each fact at its first bar into a bold start and the rest', () => {
    expect(parseFacts('Comment on the exact line. | The writer sees what worked.')).toEqual([
      { start: 'Comment on the exact line.', rest: 'The writer sees what worked.' },
    ]);
  });

  it('keeps a line without a bar as plain words and skips empty lines', () => {
    expect(
      parseFacts('Priced per school.\n\nNo real names stored. | Pupils’ data is never sold.'),
    ).toEqual([
      { start: '', rest: 'Priced per school.' },
      { start: 'No real names stored.', rest: 'Pupils’ data is never sold.' },
    ]);
  });
});

describe('parsePins', () => {
  it('reads a title and the line under it, and a title alone', () => {
    expect(parsePins('Poetry Tuesday | One group · invite only\nSwaps')).toEqual([
      { start: 'Poetry Tuesday', rest: 'One group · invite only' },
      { start: 'Swaps', rest: '' },
    ]);
  });

  it('skips a pin with an empty title, so the preview never draws an empty pin', () => {
    expect(parsePins(' | only a line')).toEqual([]);
  });
});

describe('splitHighlight', () => {
  const passage = 'Ana counted the voices again. Forty. Then, from the deepest gallery, one more.';

  it('marks the highlighted words inside the passage', () => {
    expect(splitHighlight(passage, 'Then, from the deepest gallery, one more.')).toEqual({
      before: 'Ana counted the voices again. Forty. ',
      marked: 'Then, from the deepest gallery, one more.',
      after: '',
    });
  });

  it('marks nothing when the highlight is empty or not in the passage', () => {
    expect(splitHighlight(passage, '')).toEqual({ before: passage, marked: '', after: '' });
    expect(splitHighlight(passage, 'forty-first')).toEqual({
      before: passage,
      marked: '',
      after: '',
    });
  });
});
