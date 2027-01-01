/**
 * Keeps the lines that are drawn across the page of a Word file (story S1-E3-31).
 *
 * Writers part two scenes with such a line, and the Word reader drops it, because it holds no words. So
 * each line becomes "* * *", which findChapters.ts and the editor already know as a scene break.
 * Who calls it: readWordFile.ts. What it calls: nothing.
 */

/** What a scene break looks like in a text. */
const SCENE_BREAK = '* * *';

/** A drawn line: Google Docs, Word and pandoc mark it with o:hr. */
const DRAWN_LINE = /<w:pict\b[^>]*>\s*<v:rect\b[^>]*\bo:hr="(?:t|true|1)"[^>]*>/g;

/** The style LibreOffice gives to an empty paragraph with a line under it. */
const LINE_STYLE = 'Horizontal Line';

/** What the Word reader says about a paragraph; its own types leave this open. */
interface WordParagraph {
  styleName?: string | null;
  children: unknown[];
}

/**
 * Writes "* * *" before each drawn line in the document part.
 *
 * @param mainText - the document part of the Word file
 * @returns the document part with the breaks as words
 */
export function withDrawnLinesAsText(mainText: string): string {
  return mainText.replace(DRAWN_LINE, (line) => `<w:t>${SCENE_BREAK}</w:t>${line}`);
}

/**
 * Turns LibreOffice's line paragraph into "* * *".
 *
 * @param paragraph - a paragraph, as the Word reader found it
 * @returns the same paragraph, or one with the scene break in it
 */
export function withLineStyleAsText<Paragraph extends WordParagraph>(
  paragraph: Paragraph,
): Paragraph {
  if (paragraph.styleName !== LINE_STYLE) return paragraph;
  return { ...paragraph, children: [{ type: 'text', value: SCENE_BREAK }, ...paragraph.children] };
}
