/**
 * Tests for typedPlay (S1-E11-92): what the Plays page's try box makes of each typed line.
 * Calls: readTypedPlay and renameSpeaker.
 */
import { describe, expect, it } from 'vitest';

import { readTypedPlay, renameSpeaker } from './typedPlay';

describe('readTypedPlay', () => {
  it('reads a name with a colon as a speech and brackets as a direction', () => {
    expect(readTypedPlay('(The elevator stops.)\n\nMARA: Was that you?')).toEqual([
      { kind: 'direction', words: '(The elevator stops.)' },
      { kind: 'speech', name: 'MARA', words: 'Was that you?' },
    ]);
  });

  it('gives a name alone on its line the next line as its words', () => {
    expect(readTypedPlay('MARA\nWas that you?\nTEO\nNo.')).toEqual([
      { kind: 'speech', name: 'MARA', words: 'Was that you?' },
      { kind: 'speech', name: 'TEO', words: 'No.' },
    ]);
    // Before the line is written, the name already stands in its place.
    expect(readTypedPlay('MARA')).toEqual([{ kind: 'speech', name: 'MARA', words: '' }]);
  });

  it('makes a direction of an opening bracket before it is closed', () => {
    expect(readTypedPlay('MARA: Hush.\n(She lis')).toEqual([
      { kind: 'speech', name: 'MARA', words: 'Hush.' },
      { kind: 'direction', words: '(She lis' },
    ]);
  });

  it('keeps a direction or another speaker out of a waiting name’s words', () => {
    expect(readTypedPlay('MARA\n(Silence.)\nTEO: Well?')).toEqual([
      { kind: 'speech', name: 'MARA', words: '' },
      { kind: 'direction', words: '(Silence.)' },
      { kind: 'speech', name: 'TEO', words: 'Well?' },
    ]);
  });

  it('reads acts and scenes as headings, and nothing as an empty scene', () => {
    expect(readTypedPlay('Act 1\nScene 1').map((line) => line.kind)).toEqual(['act', 'scene']);
    expect(readTypedPlay(' \n ')).toEqual([]);
  });
});

describe('renameSpeaker', () => {
  it('changes the name in every line that person speaks and leaves the others', () => {
    const lines = readTypedPlay('Mara: One.\nTeo: Two.\nMARA: Three.');
    expect(renameSpeaker(lines, 'Mara', 'Ilinca')).toEqual([
      { kind: 'speech', name: 'Ilinca', words: 'One.' },
      { kind: 'speech', name: 'Teo', words: 'Two.' },
      { kind: 'speech', name: 'Ilinca', words: 'Three.' },
    ]);
  });
});
