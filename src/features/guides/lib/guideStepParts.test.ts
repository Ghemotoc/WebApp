/**
 * Tests for where a step's blocks stand between its paragraphs (story S1-E11-126).
 */
import { describe, expect, it } from 'vitest';

import type { GuideBlock } from '@/schemas/guideBlocks';

import { guideStepParts, paragraphsOf } from './guideStepParts';

/** A checklist named by its one question, at a place. */
function blockAt(name: string, afterParagraph?: number | null): GuideBlock {
  return { type: 'checklist', questions: [name], afterParagraph };
}

/** The pieces as short words: the text, or the block's name in brackets. */
function outline(body: string, blocks: GuideBlock[]): string[] {
  return guideStepParts(body, blocks).map((part) => {
    if (part.kind === 'text') return part.markdown;
    return part.block.type === 'checklist' ? `[${part.block.questions[0]}]` : '[other]';
  });
}

describe('guideStepParts', () => {
  const body = 'One.\n\nTwo.\n\nThree.';

  it('puts a block before the text, between paragraphs and at the end', () => {
    expect(outline(body, [blockAt('end'), blockAt('first', 0), blockAt('middle', 1)])).toEqual([
      '[first]',
      'One.',
      '[middle]',
      'Two.\n\nThree.',
      '[end]',
    ]);
  });

  it('puts a block with a number past the end, or with none, after the last paragraph', () => {
    expect(outline(body, [blockAt('far', 9), blockAt('none', null)])).toEqual([
      body,
      '[far]',
      '[none]',
    ]);
  });

  it('keeps a step without blocks exactly as it was', () => {
    expect(outline('One.\n\n\n\nTwo.', [])).toEqual(['One.\n\n\n\nTwo.']);
  });

  it('shows the blocks of a step without text', () => {
    expect(outline('', [blockAt('only', 1)])).toEqual(['[only]']);
  });

  it('counts a list as one paragraph, with empty lines between its items too', () => {
    expect(paragraphsOf('Do this:\n\n1. First.\n\n2. Second.\n\n   Set in.\n\nAfter.')).toEqual([
      'Do this:',
      '1. First.\n\n2. Second.\n\n   Set in.',
      'After.',
    ]);
  });
});
