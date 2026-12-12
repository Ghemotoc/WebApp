/**
 * cmsHeadings: the anchors of a CMS text's section headings, for the "In this page" box beside a
 * help page (NEWLOOK-12b, board J26, kit `.hlside`).
 *
 * The same words always give the same anchor, so CmsMarkdown can put the id on each heading it
 * draws and HelpPageView can list the links to them without sharing any state.
 * Who uses it: CmsMarkdown (the ids) and HelpPageView (the links). What it calls: nothing.
 */
import { Children, isValidElement, type ReactNode } from 'react';

/** One section heading of a page. */
export interface CmsHeading {
  /** The heading's words, as the reader sees them. */
  text: string;
  /** The id on the heading, without the "#". */
  anchor: string;
}

/**
 * The anchor for a heading's words: "Pick a date and time" becomes "section-pick-a-date-and-time".
 * Accents go (ș becomes s), and anything that isn't a letter or a digit becomes one hyphen.
 *
 * @param text - the heading's words
 * @returns the id
 */
export function headingAnchor(text: string): string {
  // Step 1: drop the accents, so Romanian headings give plain ids.
  const plain = text.normalize('NFD').replace(/[̀-ͯ]/g, '');
  // Step 2: lower case, one hyphen between words, none at the ends.
  const words = plain
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]+/gu, '-')
    .replace(/^-+|-+$/g, '');
  return `section-${words}`;
}

/**
 * The plain words of a heading's children, however react-markdown nested them (bold, links).
 *
 * @param children - what react-markdown passes to the heading
 * @returns the words
 */
export function textOfChildren(children: ReactNode): string {
  let text = '';
  for (const child of Children.toArray(children)) {
    if (typeof child === 'string' || typeof child === 'number') {
      text += String(child);
    } else if (isValidElement<{ children?: ReactNode }>(child)) {
      text += textOfChildren(child.props.children);
    }
  }
  return text;
}

/**
 * The first- and second-level headings of a Markdown text, in order (both draw as h2: the page
 * keeps its one h1). Headings inside code blocks are skipped.
 *
 * @param markdown - the CMS text, with the brand placeholders already filled
 * @returns the headings with their anchors
 */
export function cmsHeadings(markdown: string): CmsHeading[] {
  const headings: CmsHeading[] = [];
  let isInCode = false;
  for (const line of markdown.split('\n')) {
    // Step 1: a ``` line opens or closes a code block.
    if (line.trimStart().startsWith('```')) {
      isInCode = !isInCode;
      continue;
    }
    const match = isInCode ? null : /^#{1,2}\s+(.+?)\s*#*\s*$/.exec(line);
    if (match === null) continue;
    // Step 2: the words without Markdown's marks (*bold*, _italic_, `code`, [link](address)).
    const text = (match[1] ?? '')
      .replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')
      .replace(/[*_`]/g, '')
      .trim();
    if (text !== '') headings.push({ text, anchor: headingAnchor(text) });
  }
  return headings;
}
