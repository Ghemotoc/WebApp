/**
 * Unit tests for what the staff form saves and how it names a field to fix (stories GUIDES-4 and
 * S1-E11-125).
 */
import { createInstance, type TFunction } from 'i18next';
import { beforeAll, describe, expect, it } from 'vitest';

import guidesAdmin from '@/locales/en/guidesAdmin.json';
import type { GuideContent } from '@/schemas/guides';

import { guideContentToSave, guideFieldLabelOf, guideFormOf, phraseAt } from './guideForm';

/** A guide with one block and a challenge, as the database holds it. */
const stored = {
  title: 'Dialogue',
  steps: [
    {
      heading: 'Listen',
      body: 'Text',
      blocks: [
        { type: 'markedScene', scene: 'He left.', marks: [{ phrase: 'gone', note: 'No.' }] },
      ],
    },
  ],
  tryIt: { title: 'Try it', text: 'Write.', minutes: 10, rules: ['One room', 'No names'] },
};

describe('guideContentToSave', () => {
  it('saves the blocks and the challenge the way they were stored', () => {
    expect(guideContentToSave(guideFormOf(stored))).toMatchObject(stored);
  });

  it('saves no optional part that nobody filled in', () => {
    const guide: GuideContent = {
      ...guideFormOf({ title: 'Dialogue', tryIt: { title: '', text: '', minutes: 10 } }),
      picture: { file: '', width: undefined, height: undefined },
      steps: [{ heading: 'Listen', body: 'Text', blocks: [] }],
    };
    const saved = guideContentToSave(guide) as Record<string, unknown>;
    expect(saved).not.toHaveProperty('picture');
    expect(saved).not.toHaveProperty('example');
    expect(saved.steps).toEqual([{ heading: 'Listen', body: 'Text' }]);
  });

  it('always saves the text of the exercise, because the apps can not read a guide without it', () => {
    const saved = guideContentToSave(guideFormOf({ title: 'Dialogue' }));
    expect(saved).toHaveProperty('tryIt.text', '');
  });
});

describe('guideFieldLabelOf', () => {
  let t: TFunction;
  beforeAll(async () => {
    const i18n = createInstance();
    await i18n.init({ lng: 'en', resources: { en: { guidesAdmin } }, defaultNS: 'guidesAdmin' });
    t = i18n.t;
  });

  it('says where a field of a block stands', () => {
    const label = guideFieldLabelOf(t, 'steps.2.blocks.1.cards.2.scene');
    expect(label).toBe('Step 2, Block 1, Card 2: Scene');
  });

  it('names an item of a plain list by its place', () => {
    expect(guideFieldLabelOf(t, 'steps.1.blocks.3.questions.2')).toBe(
      'Step 1, Block 3, Question 2',
    );
  });

  it('keeps the labels the form had before', () => {
    expect(guideFieldLabelOf(t, 'title')).toBe(guidesAdmin.fields.title);
  });
});

describe('phraseAt', () => {
  it('finds the phrase the database could not find in the scene', () => {
    expect(phraseAt(guideFormOf(stored), 'steps.1.blocks.1.marks.1.phrase')).toBe('gone');
  });

  it('is empty for any other field', () => {
    expect(phraseAt(guideFormOf(stored), 'steps.1.heading')).toBe('');
  });
});
