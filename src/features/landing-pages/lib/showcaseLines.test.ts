/**
 * Tests for showcaseLines (bundle LANDING-CTA): how the words staff write for a hero's product
 * picture become people's lines, paragraphs and the reader's progress.
 * Calls: showcaseLinesOf, showcaseParagraphsOf, readingProgressOf and showcaseWordsOf.
 */
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';

import {
  readingProgressOf,
  showcaseLinesOf,
  showcaseParagraphsOf,
  showcaseWordsOf,
} from './showcaseLines';

describe('showcaseLinesOf', () => {
  it('splits each line into the name before the first colon and the words after it', () => {
    expect(showcaseLinesOf('bookfox: Read it on the bus: twice.')).toEqual([
      { name: 'bookfox', words: 'Read it on the bus: twice.', isHighlighted: false },
    ]);
  });

  it('marks a line that starts with "> " as the highlighted one and skips empty lines', () => {
    expect(showcaseLinesOf('bookfox: Who?\n\n> inkwolf · Writer: Friday.')).toEqual([
      { name: 'bookfox', words: 'Who?', isHighlighted: false },
      { name: 'inkwolf · Writer', words: 'Friday.', isHighlighted: true },
    ]);
  });

  it('keeps a line with no name as words only', () => {
    expect(showcaseLinesOf('No name here')).toEqual([
      { name: '', words: 'No name here', isHighlighted: false },
    ]);
  });
});

describe('showcaseParagraphsOf', () => {
  it('splits at empty lines and highlights the paragraph marked with "> "', () => {
    expect(showcaseParagraphsOf('One.\n\n> Two.\n  \nThree.')).toEqual([
      { name: '', words: 'One.', isHighlighted: false },
      { name: '', words: 'Two.', isHighlighted: true },
      { name: '', words: 'Three.', isHighlighted: false },
    ]);
  });

  it('gives nothing for an empty field', () => {
    expect(showcaseParagraphsOf('')).toEqual([]);
  });
});

describe('readingProgressOf', () => {
  it('reads the share at the start of the meta line', () => {
    expect(readingProgressOf('62% · the place is kept')).toBe(62);
  });

  it('never goes past 100 and gives null when the line has no share', () => {
    expect(readingProgressOf('140%')).toBe(100);
    expect(readingProgressOf('Goes up Friday')).toBeNull();
  });
});

describe('showcaseWordsOf', () => {
  it('reads the picture words in the language asked for, empty when missing', () => {
    const hero: LandingBlock = {
      id: 'hero',
      kind: 'hero',
      showcase: 'forum',
      en: { title: 'Talk', showcase_title: 'Who is it?' },
      ro: { title: 'Vorbește', showcase_title: 'Cine e?' },
    };
    expect(showcaseWordsOf(hero, 'ro')).toEqual({
      label: '',
      status: '',
      title: 'Cine e?',
      text: '',
      lines: '',
      meta: '',
    });
  });
});
