/**
 * Unit tests for reading the visual blocks of a guide (story S1-E11-125).
 */
import { describe, expect, it } from 'vitest';

import { readGuideBlocks } from './guideBlocks';
import { guideContentSchema } from './guides';

/** A guide with only what every guide has. */
const plainGuide = {
  title: 'Dialogue',
  subtitle: 'Two people talk',
  intro: 'Listen first.',
  steps: [{ heading: 'Listen', body: 'Write down one line you heard.' }],
  tryIt: { title: 'Try it', text: 'Write ten lines.', minutes: 10 },
  area: 'craft',
  order: 1,
  level: 'first_steps',
  minutes: 5,
  author: 'editors',
  summary: 'How people talk on the page.',
};

describe('readGuideBlocks', () => {
  it('leaves out a block it does not know and keeps the others', () => {
    const blocks = readGuideBlocks([
      { type: 'hologram', text: 'From a later version' },
      { type: 'checklist', questions: ['Who speaks?', 'Who listens?'] },
    ]);
    expect(blocks).toEqual([{ type: 'checklist', questions: ['Who speaks?', 'Who listens?'] }]);
  });

  it('reads anything that is not a list as no blocks', () => {
    expect(readGuideBlocks('blocks')).toEqual([]);
  });
});

describe('guideContentSchema with blocks', () => {
  it('reads a step without blocks as before, with no field added', () => {
    const guide = guideContentSchema.parse(plainGuide);
    expect(guide.steps[0]).toEqual(plainGuide.steps[0]);
  });

  it('reads a text far longer than the old limits', () => {
    const intro = 'A long introduction. '.repeat(500);
    expect(guideContentSchema.parse({ ...plainGuide, intro }).intro).toBe(intro);
  });

  it('keeps the guide when an extra of the challenge can not be read', () => {
    const tryIt = { ...plainGuide.tryIt, rules: 'not a list', limit: '150 words' };
    const guide = guideContentSchema.parse({ ...plainGuide, tryIt });
    expect(guide.tryIt.rules).toBeUndefined();
    expect(guide.tryIt.limit).toBe('150 words');
  });
});
