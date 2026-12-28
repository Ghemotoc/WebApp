/** Tests for reading a play's and a poem's pieces from the stored text (bundle LAYOUTS-5). */
import type { Paragraph } from 'mdast';
import { fromMarkdown } from 'mdast-util-from-markdown';
import { describe, expect, it } from 'vitest';

import { playBlockOf, poemLinesOf } from './chapter-layout-blocks';

/** The first paragraph of some Markdown. */
function firstParagraph(markdown: string): Paragraph {
  const node = fromMarkdown(markdown).children[0];
  if (node?.type !== 'paragraph') throw new Error('expected a paragraph');
  return node;
}

/** A line's words, joined. */
function wordsOf(content: Paragraph['children']): string {
  return content
    .map((node) => {
      if ('value' in node) return node.value;
      return 'children' in node ? wordsOf(node.children) : '';
    })
    .join('');
}

const step = '\u00a0'.repeat(4);

describe('poemLinesOf', () => {
  it('splits a stanza at each line break and keeps each line’s indent in steps', () => {
    const lines = poemLinesOf(
      firstParagraph(`Rain on the roof,  \n${step}soft  \n${step}${step}softer`),
    );
    expect(lines.map((line) => line.indentSteps)).toEqual([0, 1, 2]);
    expect(lines.map((line) => wordsOf(line.content))).toEqual([
      'Rain on the roof,',
      'soft',
      'softer',
    ]);
  });

  it('counts two pasted spaces as one step and never more than four steps', () => {
    const lines = poemLinesOf(firstParagraph(`a  \n\u00a0\u00a0b  \n${step.repeat(6)}c`));
    expect(lines.map((line) => line.indentSteps)).toEqual([0, 1, 4]);
  });

  it('keeps bold and italic inside a line', () => {
    const [line] = poemLinesOf(firstParagraph('the **loud** and *soft*'));
    expect(line?.content.map((node) => node.type)).toEqual(['text', 'strong', 'text', 'emphasis']);
  });
});

describe('playBlockOf', () => {
  it('reads a speech with the colon inside or after the bold name', () => {
    expect(playBlockOf(firstParagraph('**MARA:** Eleven. Twelve.'))).toMatchObject({
      kind: 'speech',
      name: 'MARA',
    });
    const block = playBlockOf(firstParagraph('**Ion**: Ready.'));
    expect(block?.kind === 'speech' && wordsOf(block.line)).toBe('Ready.');
  });

  it('reads a paragraph all in italics as a stage direction', () => {
    const block = playBlockOf(firstParagraph('*She counts the floors.*'));
    expect(block?.kind === 'direction' && wordsOf(block.words)).toBe('She counts the floors.');
  });

  // S1-E5-31: a file made "ennui ;Mais" of two lines, because a line break holds no words.
  it('keeps the line breaks, the spaces and the footnote numbers of a stage direction', () => {
    const kindsOf = (markdown: string) => {
      const block = playBlockOf(firstParagraph(markdown));
      return block?.kind === 'direction' ? block.words.map((node) => node.type) : null;
    };
    expect(kindsOf('*First line,  \nsecond line.*')).toEqual(['text', 'break', 'text']);
    expect(kindsOf('*First line,*  \n*second line.*')).toEqual(['text', 'break', 'text']);
    const spaced = playBlockOf(firstParagraph('*She waits.* *He leaves.*'));
    expect(spaced?.kind === 'direction' && wordsOf(spaced.words)).toBe('She waits. He leaves.');
    // takeFootnotes() leaves a footnote's number in the paragraph as a part without words.
    const noted: Paragraph = {
      type: 'paragraph',
      children: [
        { type: 'emphasis', children: [{ type: 'text', value: 'She waits.' }] },
        { type: 'footnoteReference', identifier: '1' },
      ],
    };
    const block = playBlockOf(noted);
    expect(block?.kind === 'direction' && block.words.map((node) => node.type)).toEqual([
      'text',
      'footnoteReference',
    ]);
  });

  it('leaves anything else to the prose rules', () => {
    expect(playBlockOf(firstParagraph('Plain words.'))).toBeNull();
    expect(playBlockOf(firstParagraph('**Bold** without a colon.'))).toBeNull();
    expect(playBlockOf(firstParagraph('![A fence](picture:abc)'))).toBeNull();
  });
});
