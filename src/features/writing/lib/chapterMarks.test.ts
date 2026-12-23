/**
 * Bold and italic words read right for everyone (story S1-E3-17): the cases shared with the apps, and
 * every mix of looks on a short line, written and read back.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

import {
  editorDocumentToMarkdown,
  markdownToEditorDocument,
  markdownToPlainText,
  type EditorMark,
  type EditorNode,
} from './chapterMarkdown';
import { repairOldMarks, writeStyledWords, type StyledWords } from './chapterMarks';

/** The shared case file: each word with its look, and what is saved. */
interface MarkCases {
  write: { words: [look: string, text: string][]; markdown: string }[];
  repair: { stored: string; markdown: string }[];
}
const cases = JSON.parse(
  readFileSync('contracts/rule-cases/chapter-marks.json', 'utf8'),
) as MarkCases;

/** Words with their look, from a case. */
function styled(words: [look: string, text: string][]): StyledWords[] {
  return words.map(([look, text]) => ({
    text,
    isBold: look.includes('b'),
    isItalic: look.includes('i'),
  }));
}

/** One paragraph of the editor. */
function documentOf(words: [look: string, text: string][], link?: string): EditorNode {
  const content = words.map(([look, text]) => {
    const marks: EditorMark[] = [];
    if (look.includes('b')) marks.push({ type: 'bold' });
    if (look.includes('i')) marks.push({ type: 'italic' });
    if (link !== undefined) marks.push({ type: 'link', attrs: { href: link } });
    return { type: 'text', text, marks };
  });
  return { type: 'doc', content: [{ type: 'paragraph', content }] };
}

/** Each letter of a document with its look, spaces and signs left out. */
function letterLooks(document: EditorNode): string {
  return (document.content?.[0]?.content ?? [])
    .flatMap((node) => {
      const marks = node.marks?.map((mark) => mark.type[0]).filter((name) => name !== 'l') ?? [];
      return [...(node.text ?? '')]
        .filter((letter) => /\p{L}/u.test(letter))
        .map((letter) => letter + marks.sort().join(''));
    })
    .join(' ');
}

describe('writing bold and italic words', () => {
  it.each(cases.write)('saves $markdown', ({ words, markdown }) => {
    expect(writeStyledWords(styled(words))).toBe(markdown);
    const text = words.map(([, part]) => part).join('');
    expect(markdownToPlainText(markdown)).toBe(text.trim());
  });

  it('never shows an asterisk, whatever mix of looks, spaces and signs a line has', () => {
    const looks = ['', 'b', 'i', 'bi'];
    const lines = ['abcd', 'a bc', 'ab c', 'a!bc', 'ab(c', 'a😀b!', '(a) ', 'a *b'];
    for (const line of lines) {
      const letters = [...line];
      for (let mix = 0; mix < looks.length ** letters.length; mix += 1) {
        const words = letters.map((letter, index): [string, string] => [
          looks[Math.floor(mix / looks.length ** index) % looks.length] ?? '',
          letter,
        ]);
        const saved = editorDocumentToMarkdown(documentOf(words));
        expect(markdownToPlainText(saved), saved).toBe(line.trim());
        // Saving it again changes nothing, so an open chapter never looks edited.
        expect(editorDocumentToMarkdown(markdownToEditorDocument(saved))).toBe(saved);
      }
    }
  });

  it('keeps the look of every letter when bold and italic don’t cross', () => {
    const lines: [string, string][][] = [
      [
        ['b', 'one '],
        ['', 'two '],
        ['i', 'three'],
      ],
      [
        ['bi', 'one'],
        ['i', 'two'],
        ['', 'three'],
      ],
      [
        ['b', 'one '],
        ['bi', 'two '],
        ['i', 'three'],
      ],
      [
        ['i', 'one'],
        ['bi', 'two'],
        ['i', 'three'],
      ],
    ];
    for (const line of lines) {
      const typed = documentOf(line);
      const opened = markdownToEditorDocument(editorDocumentToMarkdown(typed));
      expect(letterLooks(opened)).toBe(letterLooks(typed));
    }
  });

  it('keeps a link in one piece when part of its words is bold', () => {
    const document = documentOf(
      [
        ['b', 'the '],
        ['', 'map'],
      ],
      'https://example.org/map',
    );
    expect(editorDocumentToMarkdown(document)).toBe('[**the** map](https://example.org/map)');
  });
});

describe('chapters saved before the repair', () => {
  it.each(cases.repair)('reads $stored', ({ stored, markdown }) => {
    expect(repairOldMarks(stored)).toBe(markdown);
  });

  it('opens with the look the writer gave, and is saved right the next time', () => {
    const stored =
      'Unu.\n\n> A spus **tare **și *încet *apoi.\n\n- **doi **trei\n\nPatru \\*cinci\\*.';
    const opened = markdownToEditorDocument(stored);
    expect(editorDocumentToMarkdown(opened)).toBe(
      'Unu.\n\n> A spus **tare** și *încet* apoi.\n\n- **doi** trei\n\nPatru \\*cinci\\*.',
    );
  });

  it('leaves a paragraph that reads right as it is', () => {
    const stored = 'A **bold *and italic* line** with a star \\* in it.';
    expect(editorDocumentToMarkdown(markdownToEditorDocument(stored))).toBe(stored);
  });
});
