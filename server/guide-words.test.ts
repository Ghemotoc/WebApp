/**
 * Tests for a guide's words in the page's first HTML (story S1-E11-126).
 */
import { describe, expect, it } from 'vitest';

import { guideWithBlocks } from '../src/test/fixtures/guideWithBlocks';
import { guideParagraphs } from './guide-words';

describe('guideParagraphs', () => {
  const paragraphs = guideParagraphs(guideWithBlocks);

  it('holds the words of every block and of the exercise, as plain text', () => {
    for (const words of [
      'Which line belongs to Mara?',
      'A sound starts the scene.',
      'Jonas Reed Ferryman, forty-one',
      'Here The storm starts.',
      'Is the letter still unread?',
      'The map from Treasure Island.',
      'Nobody says what the letter holds.',
    ]) {
      expect(
        paragraphs.some((paragraph) => paragraph.includes(words)),
        words,
      ).toBe(true);
    }
  });

  it('leaves out a crossed-out line and the closed sample', () => {
    const all = paragraphs.join('\n');
    expect(all).not.toContain('Her brown eyes closed.');
    expect(all).not.toContain('The seal cracked.');
  });

  it('reads a guide from before the blocks, and broken content, without failing', () => {
    const steps = [{ heading: 'Start', body: 'Write.', blocks: [{ type: 'new' }] }, null];
    expect(guideParagraphs({ summary: 'Short.', steps })).toEqual(['Short.', 'Start Write.']);
    expect(guideParagraphs({ steps: 'no', tryIt: 4 })).toEqual([]);
  });
});
