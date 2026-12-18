/**
 * Tests for moodFromTags (MOODHINT-1): which typed tags offer which mood.
 */
import { describe, expect, it } from 'vitest';

import { comparedTagWord, moodForTag, moodTagWords, suggestedMoodFromTags } from './moodFromTags';

const twelveMoods = Object.keys(moodTagWords);

describe('moodFromTags', () => {
  it('reads #trist, #sad and #heartbreak as the mood Sad', () => {
    expect(moodForTag('trist')).toBe('sad');
    expect(moodForTag('#Sad')).toBe('sad');
    expect(moodForTag('Heartbreak')).toBe('sad');
  });

  it('ignores case, accents, spaces and hyphens', () => {
    expect(comparedTagWord('Plot-twist')).toBe('plottwist');
    expect(moodForTag('Plot twist')).toBe('twisty');
    expect(moodForTag('Înfricoșător')).toBe('scary');
    expect(moodForTag('tristețe')).toBe('sad');
  });

  it('finds no mood in a tag that names none', () => {
    expect(moodForTag('dragons')).toBeNull();
    expect(moodForTag('')).toBeNull();
  });

  it('suggests the first mood the tags name that is not ticked yet', () => {
    expect(suggestedMoodFromTags(['dragons', 'trist', 'funny'], [], twelveMoods)).toEqual({
      moodSlug: 'sad',
      tag: 'trist',
    });
    expect(suggestedMoodFromTags(['trist', 'funny'], ['sad'], twelveMoods)).toEqual({
      moodSlug: 'funny',
      tag: 'funny',
    });
  });

  it('suggests nothing once two moods are ticked', () => {
    expect(suggestedMoodFromTags(['trist'], ['funny', 'dark'], twelveMoods)).toBeNull();
  });

  it('suggests nothing the moods list does not offer', () => {
    expect(suggestedMoodFromTags(['trist'], [], ['funny'])).toBeNull();
  });

  it('keeps every word list under the twelve moods of MOODS-1', () => {
    expect(twelveMoods).toHaveLength(12);
    for (const words of Object.values(moodTagWords)) {
      for (const word of words) expect(comparedTagWord(word)).toBe(word);
    }
  });
});
