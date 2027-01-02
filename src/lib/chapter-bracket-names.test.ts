/**
 * Names in brackets at the start of a stanza or a play's line (S1-E3-27 songs, S1-E3-26 audio
 * drama): which ones count, and which stay ordinary words.
 */
import { describe, expect, it } from 'vitest';

import {
  bracketNameOf,
  hasSongPart,
  hasSoundLine,
  LONGEST_BRACKET_NAME,
} from './chapter-bracket-names';
import { layoutWordsFor, songPartKindOf, soundKindOf } from './layout-words';

describe('a name in brackets', () => {
  it('is the words between the brackets, in any alphabet', () => {
    expect(bracketNameOf('[Chorus]')).toBe('Chorus');
    expect(bracketNameOf('  [ Verse 2 ] ')).toBe('Verse 2');
    expect(bracketNameOf('[副歌]')).toBe('副歌');
  });

  it('is not a sign, a half bracket, or a whole sentence', () => {
    for (const text of ['[…]', '[1]', '[Chorus', 'Chorus', '[Chorus] again', '[]']) {
      expect(bracketNameOf(text)).toBeNull();
    }
    expect(bracketNameOf(`[${'a'.repeat(LONGEST_BRACKET_NAME + 1)}]`)).toBeNull();
  });
});

describe('what a chapter holds', () => {
  it('a song has a stanza that starts with a name in bold brackets', () => {
    expect(hasSongPart('**\\[Chorus\\]**\\\nSo keep the light on')).toBe(true);
    expect(hasSongPart('First stanza\n\n**[Verse 1]**')).toBe(true);
    expect(hasSongPart('A line with **[Chorus]** in it')).toBe(false);
    expect(hasSongPart('[Chorus]\nnot bold')).toBe(false);
  });

  it('an audio drama has a line of sound or music, in any of the ten languages', () => {
    expect(hasSoundLine('**[Sound]** Wind.')).toBe(true);
    expect(hasSoundLine('**Ines:** Hm.\n\n**\\[Muzică\\]** Un violoncel.')).toBe(true);
    expect(hasSoundLine('**[Chorus]**\\\nLa la')).toBe(false);
  });
});

describe('the words that the buttons write', () => {
  it('come in the language of the story, else of the page, else in English', () => {
    expect(layoutWordsFor('ro', 'en').chorus).toBe('Refren');
    expect(layoutWordsFor('ja', 'sv').chorus).toBe('Refräng');
    expect(layoutWordsFor('ja', 'ko').chorus).toBe('Chorus');
  });

  it('are known again with a number and in capitals', () => {
    expect(songPartKindOf('VERSE 12')).toBe('verse');
    expect(songPartKindOf('Omkvæd')).toBe('chorus');
    expect(songPartKindOf('Intro')).toBeNull();
    expect(soundKindOf('SFX')).toBe('sound');
    expect(soundKindOf('Musik')).toBe('music');
    expect(soundKindOf('Mara')).toBeNull();
  });
});
