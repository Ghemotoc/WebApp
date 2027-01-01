// @vitest-environment node
/**
 * Tests for the line between scenes in .rtf and .odt files, which is a border of a paragraph
 * (follow-up of story S1-E3-32). The rules are those of borderLines.test.ts, for Word files. The
 * pieces of files are written by hand, in the shape Word and LibreOffice save them.
 */
import { describe, expect, it } from 'vitest';

import { FlatText, plainParagraph } from './flatText';
import { OpenDocumentStyles } from './openDocumentStyles';
import type { ParagraphBorders } from './paragraphBorders';
import { readRtf } from './rtfText';

/** The words of each block that comes out, in order, without the spaces around them. */
function blocksOf(html: string): string[] {
  return Array.from(html.matchAll(/<(?:p|h\d)>(.*?)<\/(?:p|h\d)>/g), (match) =>
    (match[1] ?? '').trim(),
  );
}

/** What the writer of each kind of file calls a border. */
interface FileKind {
  blocks: (paragraphs: TestParagraph[]) => string[];
}

/** A paragraph: its words, the sides with a border, and the name of its style. */
interface TestParagraph {
  words: string;
  sides?: string[];
  look?: string;
  style?: string;
}

const rtfStyles =
  '{\\stylesheet{\\s0 Normal;}{\\s1\\outlinelevel0 heading 1;}{\\s2 Title;}{\\s3 Horizontal Line;}{\\s4 toc 1;}}';
const rtfStyleNumbers = new Map([
  ['Heading 1', 1],
  ['Title', 2],
  ['Horizontal Line', 3],
]);

/** Reads the text of an RTF file. */
function rtfBlocks(text: string): string[] {
  const file = `{\\rtf1\\ansi${rtfStyles}${text}}`;
  return blocksOf(readRtf(new TextEncoder().encode(file), 'en').html);
}

/** An RTF paragraph, as Word writes it. */
function rtfParagraph({ words, sides = [], look = 's', style = '' }: TestParagraph): string {
  const borders = sides.map((side) => `\\brdr${side.charAt(0)}\\brdr${look}\\brdrw15\\brsp20 `);
  return `\\pard\\plain \\s${rtfStyleNumbers.get(style) ?? 0}${borders.join('')} ${words}\\par `;
}

/** The styles of an OpenDocument file with one style for each paragraph. */
function openStyles(paragraphs: TestParagraph[]): OpenDocumentStyles {
  const styles = new OpenDocumentStyles();
  const written = paragraphs.map(({ sides = [], look = 'solid', style = '' }, index) => {
    const borders = ['top', 'bottom', 'left', 'right'].map(
      (side) => `fo:border-${side}="${sides.includes(side) ? `0.5pt ${look} #000000` : 'none'}"`,
    );
    const parent = style.replace(/ /g, '_20_');
    return `<style:style style:name="P${index}" style:family="paragraph" style:parent-style-name="${parent}"><style:paragraph-properties ${borders.join(' ')}/></style:style><style:style style:name="${parent}" style:family="paragraph"/>`;
  });
  styles.read(written.join(''));
  return styles;
}

/** The blocks of an OpenDocument file with these paragraphs. */
function openBlocks(paragraphs: TestParagraph[]): string[] {
  const styles = openStyles(paragraphs);
  const text = new FlatText();
  for (const [index, { words, style }] of paragraphs.entries()) {
    const { borders, isDrawnLine } = styles.styleOf('paragraph', `P${index}`);
    const headingLevel = style === 'Heading 1' ? 1 : 0;
    const paragraph = text.startParagraph({
      ...plainParagraph,
      headingLevel,
      borders,
      isSceneBreak: isDrawnLine,
    });
    text.addWords(paragraph, words, { isBold: false, isItalic: false, link: '' });
  }
  return blocksOf(text.toHtml());
}

const kinds: [string, FileKind][] = [
  ['.rtf', { blocks: (paragraphs) => rtfBlocks(paragraphs.map(rtfParagraph).join('')) }],
  ['.odt', { blocks: openBlocks }],
];

describe.each(kinds)('the line between scenes in an %s file', (_, { blocks }) => {
  it('becomes a scene break after the paragraph that carries it', () => {
    expect(blocks([{ words: 'One', sides: ['bottom'] }, { words: 'Two' }])).toEqual([
      'One',
      '* * *',
      'Two',
    ]);
  });

  it('is kept under an empty paragraph, and above the next scene', () => {
    const empty = [{ words: 'One' }, { words: '', sides: ['bottom'] }, { words: 'Two' }];
    expect(blocks(empty)).toEqual(['One', '* * *', 'Two']);
    const above = [{ words: 'One' }, { words: 'Two', sides: ['top'] }];
    expect(blocks(above)).toEqual(['One', '* * *', 'Two']);
  });

  it('counts once when neighbors share it, and twice when they stand apart or look different', () => {
    const one = { words: 'One', sides: ['bottom'] };
    const two = { words: 'Two', sides: ['bottom'] };
    expect(blocks([one, two, { words: 'Three' }])).toEqual(['One', 'Two', '* * *', 'Three']);
    const apart = ['One', '* * *', 'Two', '* * *'];
    expect(blocks([one, { words: '' }, two])).toEqual(apart);
    expect(blocks([one, { ...two, look: 'dot' }])).toEqual(apart);
  });

  it('is no scene break at a heading or a title, or when the paragraph has a box', () => {
    const line = ['bottom'];
    expect(blocks([{ words: 'Book', sides: line, style: 'Title' }])).toEqual(['Book']);
    expect(blocks([{ words: 'Rain', sides: line, style: 'Heading 1' }])).toEqual(['Rain']);
    expect(blocks([{ words: 'A letter', sides: ['top', 'bottom'] }])).toEqual(['A letter']);
    expect(blocks([{ words: 'A note', sides: ['left'] }])).toEqual(['A note']);
  });

  it('counts once in the line style of LibreOffice, which has a border too', () => {
    const line = { words: '', sides: ['bottom'], style: 'Horizontal Line' };
    expect(blocks([{ words: 'One' }, line, { words: 'Two' }])).toEqual(['One', '* * *', 'Two']);
  });
});

describe('the borders of an RTF file', () => {
  it('leave out those of tables, pages and letters, and one that was taken away', () => {
    expect(
      rtfBlocks('\\pard\\trowd\\trbrdrb\\brdrs\\clbrdrb\\brdrs\\pgbrdrb\\brdrs One\\par'),
    ).toEqual(['One']);
    expect(rtfBlocks('\\pard\\brdrb\\brdrs\\brdrb\\brdrnone One\\par')).toEqual(['One']);
    expect(rtfBlocks('\\pard\\box\\brdrs One\\par')).toEqual(['One']);
  });

  it('end with the paragraph settings, and leave out a contents list and hidden text', () => {
    expect(rtfBlocks('\\pard\\brdrb\\brdrs One\\par\\pard Two\\par')).toEqual([
      'One',
      '* * *',
      'Two',
    ]);
    expect(rtfBlocks('\\pard\\s4\\brdrb\\brdrs Rain 1\\par\\pard Two\\par')).toEqual(['Two']);
    expect(rtfBlocks('\\pard\\brdrb\\brdrs\\v Secret\\par\\pard\\v0 Two\\par')).toEqual(['Two']);
  });

  it('end an open list, so the next scene starts after it', () => {
    const item = '\\pard{\\listtext 1.\\tab}\\ls1\\brdrb\\brdrs One\\par\\pard Two\\par';
    expect(readRtf(new TextEncoder().encode(`{\\rtf1 ${item}}`), 'en').html).toBe(
      '<ol><li><p>One</p></li></ol><p>* * *</p><p>Two</p>',
    );
  });
});

describe('the borders of an OpenDocument style', () => {
  /** The borders a style ends up with. */
  function bordersOf(own: string, parent: string): ParagraphBorders {
    const styles = new OpenDocumentStyles();
    styles.read(
      `<style:style style:name="A" style:family="paragraph"><style:paragraph-properties ${parent}/></style:style>` +
        `<style:style style:name="B" style:family="paragraph" style:parent-style-name="A"><style:paragraph-properties ${own}/></style:style>`,
    );
    return styles.styleOf('paragraph', 'B').borders;
  }

  it('come from the style it is based on, unless it names its own', () => {
    const line = '1pt solid #000000';
    expect(bordersOf('', `fo:border-bottom="${line}"`).bottom).toBe(line);
    expect(bordersOf('fo:border="none"', `fo:border-bottom="${line}"`).bottom).toBe('');
    expect(bordersOf(`fo:border="none" fo:border-top="${line}"`, '')).toEqual({
      top: line,
      bottom: '',
      left: '',
      right: '',
    });
  });
});
