/**
 * Turns a Markdown or plain text file into editor blocks (story S1-E3-31; Sam, 1 Jan 2027).
 *
 * This runs in the background worker, because a file of a strange shape can take the Markdown reader
 * a minute or more. There the page stays usable, and its time limit and Cancel work.
 * Who calls it: manuscriptWorker.ts. What it calls: markdownToEditorDocument, plainTextBlocks.ts and
 * sectionBlocks.ts.
 */
import { fromMarkdown } from 'mdast-util-from-markdown';

import { markdownToEditorDocument } from '@/features/writing/lib/chapterMarkdown';

import { plainTextBlocks } from './plainTextBlocks';
import { headingWords, tidyBlocks, type ManuscriptSection } from './sectionBlocks';

/** The words of a Markdown heading, read the way a chapter's text is. */
function markdownHeadingWords(source: string): string {
  const [line] = markdownToEditorDocument(source).content ?? [];
  return headingWords((line?.content ?? []).map((part) => part.text ?? '').join(''));
}

/** Where each "# " heading of a Markdown file begins and ends. */
function markdownHeadings(markdown: string): { start: number; end: number }[] {
  return fromMarkdown(markdown).children.flatMap((node) => {
    const start = node.position?.start.offset;
    const end = node.position?.end.offset;
    const isHeadingOne = node.type === 'heading' && node.depth === 1;
    return isHeadingOne && start !== undefined && end !== undefined ? [{ start, end }] : [];
  });
}

/**
 * A Markdown file as sections, cut at its "# " headings.
 *
 * @param markdown - the file's text
 * @returns the sections in order
 */
export function markdownSections(markdown: string): ManuscriptSection[] {
  const headings = markdownHeadings(markdown);
  // The text before the first heading, and then the text from each heading to the next.
  return [{ start: 0, end: 0 }, ...headings].map(({ start, end }, index) => {
    const textEnd = headings[index]?.start ?? markdown.length;
    const { content } = markdownToEditorDocument(markdown.slice(end, textEnd));
    const heading = index === 0 ? null : markdownHeadingWords(markdown.slice(start, end));
    return { heading, blocks: tidyBlocks(content ?? []) };
  });
}

/**
 * How many pictures a Markdown file names; they don't come along.
 *
 * @param markdown - the file's text
 * @returns their number
 */
export function picturesIn(markdown: string): number {
  return markdown.match(/!\[[^\]\n]*\]\([^)\n]*\)/g)?.length ?? 0;
}

/**
 * A plain text as one section; its chapters are found by their lines later (findChapters.ts).
 *
 * @param text - the file's text
 * @returns the section
 */
export function plainTextSections(text: string): ManuscriptSection[] {
  return [{ heading: null, blocks: tidyBlocks(plainTextBlocks(text)) }];
}
