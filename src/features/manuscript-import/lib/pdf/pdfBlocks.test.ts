/**
 * What the PDF import makes of the lines of a page (story S1-E3-41).
 *
 * The pages here are written out by hand, as pdf.js would give them: one piece a line.
 */
import { describe, expect, it } from 'vitest';

import type { ManuscriptSection } from '../sectionBlocks';

import { pdfSections } from './pdfBlocks';
import type { PdfPage, PdfPiece } from './pdfTypes';

/** A line of a page that is 400 points wide, with margins of 50; a letter is 5 points wide. */
function line(text: string, baseline: number, { left = 50, size = 11 } = {}): PdfPiece {
  return { text, left, baseline, width: text.length * 5, size, isRightToLeft: false };
}

/** A page with these lines. */
const page = (...pieces: PdfPiece[]): PdfPage => ({ width: 400, pieces });

/** Each block as text, with "/" for a line break and "## " before a heading. */
function shown(sections: ManuscriptSection[]): string[] {
  return sections.flatMap(({ heading, blocks }) => [
    ...(heading === null ? [] : [`# ${heading}`]),
    ...blocks.map((block) => {
      if (block.type === 'horizontalRule') return '* * *';
      const words = (block.content ?? []).map((node) => node.text ?? '/').join('');
      return block.type === 'heading' ? `## ${words}` : words;
    }),
  ]);
}

// Lines long enough to reach the right margin (60 letters are 300 points).
const full = 'the sea was grey and the wind came over the wall all night on';
const end = 'and then it stopped.';

describe('the paragraphs of a PDF', () => {
  it('joins the lines that the program wrapped, also without space between paragraphs', () => {
    const { joined } = pdfSections(
      [page(line(full, 500), line(full, 486), line(end, 472), line(full, 458), line(end, 444))],
      'en',
    );
    expect(shown(joined)).toEqual([`${full} ${full} ${end}`, `${full} ${end}`]);
  });

  it('keeps the lines of a poem inside a story, also when they are joined', () => {
    const { joined } = pdfSections(
      [
        page(
          line(full, 500),
          line(end, 486),
          line('Keep one jar for the dark,', 460),
          line('and one for the door.', 446),
        ),
      ],
      'en',
    );
    expect(shown(joined)).toEqual([
      `${full} ${end}`,
      'Keep one jar for the dark,/and one for the door.',
    ]);
  });

  it('keeps every line when the writer asks for it', () => {
    const { kept } = pdfSections([page(line(full, 500), line(full, 486), line(end, 472))], 'en');
    expect(shown(kept)).toEqual([`${full}/${full}/${end}`]);
  });

  it('starts a chapter at each larger heading and at a line such as "Chapter 2"', () => {
    const { joined } = pdfSections(
      [
        page(
          line('The visitors', 540, { size: 18 }),
          line(full, 500),
          line(end, 486),
          line('Chapter 2', 460),
          line(full, 440),
          line(end, 426),
        ),
      ],
      'en',
    );
    // findChapters.ts starts a chapter at the smaller line too.
    expect(shown(joined)).toEqual([
      '# The visitors',
      `${full} ${end}`,
      '## Chapter 2',
      `${full} ${end}`,
    ]);
  });

  it('leaves out page numbers and a title that every page repeats', () => {
    const pages = [1, 2, 3, 4].map((number) =>
      page(line('My Book', 570), line(`${end} ${String(number)}x`, 500), line(String(number), 30)),
    );
    const words = shown(pdfSections(pages, 'en').joined).join(' ');
    expect(words).not.toContain('My Book');
    expect(words).not.toMatch(/ [1-4]( |$)/);
  });

  it('puts a word cut by a hyphen together again', () => {
    const cut = `${full} to-`;
    const { joined } = pdfSections(
      [page(line(cut, 500), line('gether they went home at last.', 486))],
      'en',
    );
    expect(shown(joined)).toEqual([`${full} together they went home at last.`]);
  });

  it('reads two columns one after the other', () => {
    const column = (left: number, name: string) =>
      Array.from({ length: 12 }, (_, i) =>
        line(`${name} column words ${String(i)}`, 500 - i * 14, { left }),
      );
    const { kept } = pdfSections([page(...column(50, 'first'), ...column(220, 'second'))], 'en');
    const words = shown(kept).join('/');
    expect(words.indexOf('first column words 11')).toBeLessThan(
      words.indexOf('second column words 0'),
    );
  });
});
