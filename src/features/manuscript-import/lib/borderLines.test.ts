/**
 * Tests for the line that Word makes from "---" (story S1-E3-38). The pieces of files are written by
 * hand, in the shape Word saves them.
 * Who runs it: Vitest (`npm test`), in CI on every pull request.
 */
import { describe, expect, it } from 'vitest';

import { withBorderLinesAsText } from './borderLines';

/** The border Word gives the paragraph above when somebody types --- and presses Enter. */
const LINE = '<w:bottom w:val="single" w:sz="6" w:space="1" w:color="auto"/>';
const LINE_ABOVE = '<w:top w:val="single" w:sz="6" w:space="1" w:color="auto"/>';

/** A paragraph with a border on the sides given, and a style when one is named. */
function paragraph(words: string, sides = '', style = ''): string {
  const styleTag = style === '' ? '' : `<w:pStyle w:val="${style}"/>`;
  const borders = sides === '' ? '' : `<w:pBdr>${sides}</w:pBdr>`;
  return `<w:p w:rsidR="00A1"><w:pPr>${styleTag}${borders}</w:pPr><w:r><w:t>${words}</w:t></w:r></w:p>`;
}

/** The words of each paragraph that comes out, in order. */
function wordsOf(body: string, styles = ''): string[] {
  const text = withBorderLinesAsText(`<w:document><w:body>${body}</w:body></w:document>`, styles);
  return Array.from(text.matchAll(/<w:t>([^<]*)<\/w:t>/g), (match) => match[1] ?? '');
}

describe('the line between scenes that Word makes from ---', () => {
  it('becomes a scene break after the paragraph that carries it', () => {
    const body = paragraph('It rained.', LINE) + paragraph('It stopped.');
    expect(wordsOf(body)).toEqual(['It rained.', '* * *', 'It stopped.']);
  });

  it('is kept under an empty paragraph, and when it is double, dotted or wavy', () => {
    for (const look of ['double', 'dotted', 'wave', 'thinThickThinSmallGap']) {
      const body =
        paragraph('One') + paragraph('', LINE.replace('single', look)) + paragraph('Two');
      expect(wordsOf(body)).toEqual(['One', '', '* * *', 'Two']);
    }
  });

  it('is kept when it is drawn above the next scene', () => {
    const body = paragraph('One') + paragraph('Two', LINE_ABOVE);
    expect(wordsOf(body)).toEqual(['One', '* * *', 'Two']);
  });

  it('counts once when neighbors share it, because Word draws it once', () => {
    const below = paragraph('One', LINE) + paragraph('Two', LINE) + paragraph('Three');
    expect(wordsOf(below)).toEqual(['One', 'Two', '* * *', 'Three']);
    const above = paragraph('One') + paragraph('Two', LINE_ABOVE) + paragraph('Three', LINE_ABOVE);
    expect(wordsOf(above)).toEqual(['One', '* * *', 'Two', 'Three']);
  });

  it('is no scene break under a heading or a title, in any language of Word', () => {
    const styles =
      '<w:styles><w:style w:type="paragraph" w:styleId="Titlu1"><w:name w:val="heading 1"/></w:style>' +
      '<w:style w:type="paragraph" w:styleId="Titlu"><w:name w:val="Title"/></w:style></w:styles>';
    const body = paragraph('The book', LINE, 'Titlu') + paragraph('Chapter 1', LINE, 'Titlu1');
    expect(wordsOf(body, styles)).toEqual(['The book', 'Chapter 1']);
  });

  it('is left to the other reader in the line style of LibreOffice, so it counts once', () => {
    const styles =
      '<w:styles><w:style w:type="paragraph" w:styleId="HorizontalLine"><w:name w:val="Horizontal Line"/></w:style></w:styles>';
    const body = paragraph('One') + paragraph('', LINE, 'HorizontalLine') + paragraph('Two');
    expect(wordsOf(body, styles)).toEqual(['One', '', 'Two']);
  });

  it('is no scene break when the paragraph has a box or a line on both sides', () => {
    expect(wordsOf(paragraph('A letter', LINE_ABOVE + LINE))).toEqual(['A letter']);
    expect(wordsOf(paragraph('A note', '<w:left w:val="single"/>'))).toEqual(['A note']);
  });

  it('is gone when the writer took it away', () => {
    const switchedOff = paragraph('One', '<w:bottom w:val="nil"/>');
    const beforeChange = `<w:p><w:pPr><w:pPrChange w:id="1"><w:pPr><w:pBdr>${LINE}</w:pBdr></w:pPr></w:pPrChange></w:pPr><w:r><w:t>Two</w:t></w:r></w:p>`;
    expect(wordsOf(switchedOff + beforeChange)).toEqual(['One', 'Two']);
  });

  it('leaves the lines of a table and the margins of a page alone', () => {
    const table = `<w:tbl><w:tblPr><w:tblBorders>${LINE}</w:tblBorders></w:tblPr><w:tr><w:tc>${paragraph('Cell')}</w:tc></w:tr></w:tbl>`;
    const body = `${table}<w:p/><w:sectPr><w:pgMar w:top="1440" w:bottom="1440"/></w:sectPr>`;
    expect(wordsOf(body)).toEqual(['Cell']);
  });

  it('stands after the whole paragraph when a text box lies inside it', () => {
    const box = `<w:p><w:pPr><w:pBdr>${LINE}</w:pBdr></w:pPr><w:r><w:txbxContent>${paragraph('In the box')}</w:txbxContent></w:r><w:r><w:t>One</w:t></w:r></w:p>`;
    expect(wordsOf(box + paragraph('Two'))).toEqual(['In the box', 'One', '* * *', 'Two']);
  });
});
