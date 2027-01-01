/** Which words the link to a prompt's stories has (S1-E11-129). */
import { describe, expect, it } from 'vitest';

import { readWordsOf } from './readWords';

const nothing = { story: 0, poem: 0, play: 0, other: 0 };

describe('readWordsOf', () => {
  it('has no words while nobody has written from the prompt', () => {
    expect(readWordsOf(nothing)).toBeNull();
  });

  it('counts the stories, the poems or the plays when there is only one kind', () => {
    expect(readWordsOf({ ...nothing, story: 3 })).toEqual({ kind: 'story', count: 3 });
    expect(readWordsOf({ ...nothing, poem: 1 })).toEqual({ kind: 'poem', count: 1 });
  });

  it('counts nothing when people wrote different things, or an essay', () => {
    expect(readWordsOf({ ...nothing, story: 2, play: 1 })).toEqual({ kind: 'mixed' });
    expect(readWordsOf({ ...nothing, story: 2, other: 1 })).toEqual({ kind: 'mixed' });
    expect(readWordsOf({ ...nothing, other: 1 })).toEqual({ kind: 'mixed' });
  });
});
