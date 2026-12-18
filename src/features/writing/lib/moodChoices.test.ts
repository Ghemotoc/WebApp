/**
 * Tests for moodChoices (MOODS-1): a story keeps at most two moods, in the order ticked.
 */
import { describe, expect, it } from 'vitest';

import { toggledMoods } from './moodChoices';

describe('toggledMoods', () => {
  it('ticks a mood while there is room, keeping the order ticked', () => {
    expect(toggledMoods([], 'sad')).toEqual(['sad']);
    expect(toggledMoods(['sad'], 'hopeful')).toEqual(['sad', 'hopeful']);
  });

  it('unticks a ticked mood', () => {
    expect(toggledMoods(['sad', 'hopeful'], 'sad')).toEqual(['hopeful']);
  });

  it('refuses a third mood, so the writer unticks one first', () => {
    expect(toggledMoods(['sad', 'hopeful'], 'cosy')).toBeNull();
  });
});
