/**
 * Tests for planSample: the Story Atlas page's lines, and what happens to half a line in the staff
 * preview (S1-E11-97).
 */
import { describe, expect, it } from 'vitest';

import {
  parsePlanActs,
  parsePlanIdeas,
  parsePlanPeople,
  parsePlanSheet,
  parseSharedPeople,
} from './planSample';

describe('planSample', () => {
  it('reads characters and leaves out a line without a name', () => {
    expect(parsePlanPeople('Mara Rus | Sings alto\n | nobody')).toEqual([
      { name: 'Mara Rus', words: 'Sings alto' },
    ]);
  });

  it('reads the known parts of a character’s page only', () => {
    expect(parsePlanSheet('voice | Counts aloud.\nshoes | Red.')).toEqual([
      { part: 'voice', words: 'Counts aloud.' },
    ]);
  });

  it('puts chapters under their acts, in order', () => {
    const acts = parsePlanActs(
      'Act 1 | 1 | Fifteen | Mara | 2400 | published\nAct 3 | 16 | Spring | Mara | 240 | draft\nAct 1 | 2 | The boy | Mara | x | published',
    );
    expect(acts.map((act) => [act.name, act.chapters.length])).toEqual([
      ['Act 1', 2],
      ['Act 3', 1],
    ]);
    expect(acts[1]?.chapters[0]).toEqual({
      number: 16,
      title: 'Spring',
      teller: 'Mara',
      wordCount: 240,
      isPublished: false,
    });
    expect(acts[0]?.chapters[1]?.wordCount).toBe(0);
  });

  it('reads notes with their kind and their tick', () => {
    expect(
      parsePlanIdeas(
        'question | Mara | Is she wrong?\ndecision | Dobre | She knew. | done\nx | y | z',
      ),
    ).toEqual([
      { kind: 'question', about: 'Mara', words: 'Is she wrong?', isDone: false },
      { kind: 'decision', about: 'Dobre', words: 'She knew.', isDone: true },
    ]);
  });

  it('shows a shared character from the start when no chapter is given', () => {
    expect(parseSharedPeople('Mara | Alto\nElena | Nurse | 3').map((one) => one.chapter)).toEqual([
      1, 3,
    ]);
  });
});
