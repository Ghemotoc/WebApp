/**
 * Tests for the how-to's editing shape and its Markdown text (COOK-3a, board K02).
 */
import { describe, expect, it } from 'vitest';

import {
  howToDraftFrom,
  howToFieldsFrom,
  howToProblems,
  howToStartFromText,
  isHowToEmpty,
  totalMinutesOf,
} from './howToDraft';
import { howToToMarkdown, type HowToTextLabels } from './howToMarkdown';

/** Two pictures of the chapter. */
const photoId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';
const stepPhotoId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b02';

const labels: HowToTextLabels = {
  difficulty: 'Difficulty',
  time: 'Time',
  makes: 'Makes',
  materials: 'Materials',
  tools: 'Tools',
  safetyNotes: 'Safety notes',
  steps: 'Steps',
  storyBehind: 'The story behind it',
  level: (difficulty) => (difficulty === 'some_practice' ? 'Some practice' : difficulty),
  duration: (minutes) => `${Math.floor(minutes / 60)} h ${minutes % 60} min`,
  check: (check) => `Check: ${check}`,
  locale: 'en',
};

const saved = {
  difficulty: 'some_practice',
  total_minutes: 150,
  makes: '4 legs, 45 cm',
  risky_work: true,
  materials: [
    { quantity: 2, item: 'pine battens', note: '45 mm' },
    { quantity: 1, unit: 'sheet', item: 'sandpaper, grit 120' },
  ],
  tools: ['tape measure', 'try square'],
  safety_notes: 'Clamp the batten before sawing.',
  steps: [{ text: 'Mark 45 cm.', check: 'the line goes all round' }, { text: 'Saw.' }],
};

describe('howToDraftFrom and howToFieldsFrom', () => {
  it('splits the total time into hours and minutes and saves it back as minutes', () => {
    const draft = howToDraftFrom(saved);
    expect(draft.hours).toBe('2');
    expect(draft.minutes).toBe('30');
    expect(howToFieldsFrom(draft)).toEqual(saved);
  });

  it('starts empty from nothing or from fields it cannot read', () => {
    expect(isHowToEmpty(howToDraftFrom(null))).toBe(true);
    expect(isHowToEmpty(howToDraftFrom({ difficulty: 'impossible' }))).toBe(true);
  });

  it('leaves out empty materials, tools and steps when it saves', () => {
    const draft = howToDraftFrom(null);
    draft.materials = [{ key: 'a', quantity: '', unit: ' ', item: '', note: '' }];
    draft.tools = [{ key: 'b', text: '  ' }];
    draft.steps = [{ key: 'c', text: '', check: 'x', picture: null }];
    const fields = howToFieldsFrom(draft);
    expect(fields.materials).toEqual([]);
    expect(fields.tools).toEqual([]);
    expect(fields.steps).toEqual([]);
  });

  it('keeps the risky-work tick only when it is on', () => {
    const draft = howToDraftFrom(saved);
    draft.riskyWork = false;
    expect(howToFieldsFrom(draft).risky_work).toBeUndefined();
  });
});

describe('totalMinutesOf', () => {
  it('adds hours and minutes, and counts nothing typed as no time', () => {
    expect(totalMinutesOf({ hours: '1', minutes: '15' })).toBe(75);
    expect(totalMinutesOf({ hours: '', minutes: '45' })).toBe(45);
    expect(totalMinutesOf({ hours: '', minutes: '' })).toBeUndefined();
    expect(totalMinutesOf({ hours: '0', minutes: '0' })).toBeUndefined();
  });

  it('never goes past a year, so the save is never refused', () => {
    expect(totalMinutesOf({ hours: '9999', minutes: '' })).toBe(525600);
  });
});

describe('howToProblems', () => {
  it('names every required part an empty guide misses', () => {
    expect(howToProblems(howToDraftFrom(null)).missing).toEqual([
      'difficulty',
      'time',
      'materials',
      'steps',
    ]);
  });

  it('asks for safety notes once the work is risky, and finds empty steps', () => {
    const draft = howToDraftFrom({ ...saved, safety_notes: undefined });
    draft.steps.push({ key: 'new', text: ' ', check: '', picture: null });
    const problems = howToProblems(draft);
    expect(problems.missing).toEqual(['safety_notes']);
    expect(problems.emptySteps).toEqual([3]);
  });
});

describe('howToStartFromText', () => {
  it('turns each paragraph into a step with no check line', () => {
    const { steps } = howToStartFromText('Mark the wood.\n\nCut it.');
    expect(steps.map((step) => [step.text, step.check])).toEqual([
      ['Mark the wood.', ''],
      ['Cut it.', ''],
    ]);
  });

  it('keeps the pictures: the first on top, the next on the step before it (S1-E3-14)', () => {
    const start = howToStartFromText(
      `![Shelf](picture:${photoId})\n\nCut it.\n\n![Saw](picture:${stepPhotoId})`,
    );
    expect(start.picture).toEqual({ id: photoId, alt: 'Shelf' });
    expect(start.steps).toMatchObject([{ text: 'Cut it.', picture: { id: stepPhotoId } }]);
  });
});

describe('howToToMarkdown', () => {
  it('writes the guide in the order readers meet it, safety notes before the steps', () => {
    const text = howToToMarkdown(howToFieldsFrom(howToDraftFrom(saved)), labels);
    expect(text).toBe(
      [
        'Difficulty Some practice · Time 2 h 30 min · Makes 4 legs, 45 cm',
        '## Materials',
        '- 2 pine battens (45 mm)\n- 1 sheet sandpaper, grit 120',
        '## Tools',
        '- tape measure\n- try square',
        '## Safety notes',
        'Clamp the batten before sawing.',
        '## Steps',
        '1. Mark 45 cm. (Check: the line goes all round)\n2. Saw.',
      ].join('\n\n'),
    );
  });

  it('keeps the writer’s words as words, never as formatting', () => {
    const text = howToToMarkdown(
      { ...howToFieldsFrom(howToDraftFrom(null)), tools: ['*glue*'] },
      labels,
    );
    expect(text).toContain('\\*glue\\*');
  });

  it('writes the photo of the finished piece first and a step photo after its step (S1-E3-14)', () => {
    const guide = {
      picture: { id: photoId, alt: 'A stool' },
      steps: [{ text: 'Saw.', picture: { id: stepPhotoId, alt: 'A saw' } }, { text: 'Sand.' }],
    };
    expect(howToToMarkdown(howToFieldsFrom(howToDraftFrom(guide)), labels)).toBe(
      [
        `![A stool](picture:${photoId})`,
        '## Steps',
        '1. Saw.',
        `![A saw](picture:${stepPhotoId})`,
        '2. Sand.',
      ].join('\n\n'),
    );
  });

  it('is empty when nothing is filled in', () => {
    expect(howToToMarkdown(howToFieldsFrom(howToDraftFrom(null)), labels)).toBe('');
  });
});
