/**
 * Unit tests for a guide in another language laid over the English one (story S1-E11-125).
 */
import { describe, expect, it } from 'vitest';

import type { GuideContent } from '@/schemas/guides';

import { guideFormOf } from './guideForm';
import { laidOverEnglish } from './guideTranslation';

/** The English guide: two steps, blocks in the first. */
const english: GuideContent = guideFormOf({
  title: 'Dialogue',
  steps: [
    {
      heading: 'Listen',
      body: 'Text',
      blocks: [
        { type: 'checklist', afterParagraph: 1, questions: ['Who speaks?', 'Who listens?'] },
        { type: 'markedScene', scene: 'He left.', marks: [{ phrase: 'left', note: 'Short.' }] },
      ],
    },
    { heading: 'Write', body: 'Text' },
  ],
  tryIt: { title: 'Try it', text: 'Write.', minutes: 12, limit: '150 words' },
});

/** The Romanian guide, saved when English had its blocks in the other order. */
const romanian: GuideContent = guideFormOf({
  title: 'Dialogul',
  steps: [
    {
      heading: 'Ascultă',
      body: 'Text',
      blocks: [
        { type: 'markedScene', scene: 'A plecat.', marks: [{ phrase: 'plecat', note: 'Scurt.' }] },
        { type: 'checklist', questions: ['Cine vorbește?'] },
      ],
    },
  ],
  tryIt: { title: 'Încearcă', text: 'Scrie.', minutes: 5 },
});

describe('laidOverEnglish', () => {
  it('leaves a guide without an English one as it is', () => {
    expect(laidOverEnglish(romanian, null)).toBe(romanian);
  });

  it('takes the order and settings of the English blocks and keeps the translated words', () => {
    const [first] = laidOverEnglish(romanian, english).steps;
    expect(first?.blocks).toEqual([
      { type: 'checklist', afterParagraph: 1, questions: ['Cine vorbește?', ''] },
      { type: 'markedScene', scene: 'A plecat.', marks: [{ phrase: 'plecat', note: 'Scurt.' }] },
    ]);
  });

  it('adds an empty step and empty words for what English has and the translation lacks', () => {
    const guide = laidOverEnglish(romanian, english);
    expect(guide.steps[1]).toEqual({ heading: '', body: '' });
    expect(guide.tryIt).toMatchObject({ title: 'Încearcă', minutes: 12, limit: '' });
  });
});
