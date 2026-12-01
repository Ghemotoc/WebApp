/**
 * A chapter's inline text (bold, italic, links, line breaks, footnote numbers) as pdfmake runs, for
 * the shared PDF builder (bundle ADMIN-2, part d; moved out of chapterTextToPdf.ts in bundle
 * LAYOUTS-5 so the play and poem layouts, layoutsToPdf.ts, draw their words the same way).
 * Who calls it: chapterTextToPdf() and layoutsToPdf.ts. What it calls: the shared link check; it
 * builds plain objects and never loads pdfmake itself.
 */
import type { Content, ContentText } from 'pdfmake/interfaces';
import type { Link, Nodes as MarkdownNode, PhrasingContent } from 'mdast';

import { isAllowedLink } from '@/lib/safe-links';

import { withEmojiFont } from './emojiRuns';
import { PDF_STYLES } from './pdfStyles';

/** The look of a run of text, carried down through bold, italic and links. */
export interface RunStyle {
  bold: boolean;
  italics: boolean;
  /** The link's address inside a link; undefined elsewhere. */
  link?: string;
  /** Printed in capitals (a play's acts, LAYOUTS-5); pdfmake has no capitals setting. */
  allCaps?: boolean;
}

/** Plain text: neither bold nor italic, no link. */
export const plainStyle: RunStyle = { bold: false, italics: false };

/** Text from a node, flattened, for the pieces we don't keep (code, raw HTML). */
export function plainTextOf(node: MarkdownNode): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  if ('children' in node) return node.children.map((child) => plainTextOf(child)).join('');
  return '';
}

/** One run of text in the given look; inside a link it gets the link style and address. */
export function textRun(text: string, style: RunStyle): ContentText {
  const shown = style.allCaps === true ? text.toLocaleUpperCase() : text;
  // An emoji gets the emoji font; the words keep the text font (emojiRuns.ts).
  const run: ContentText = { text: withEmojiFont(shown), bold: style.bold, italics: style.italics };
  if (style.link !== undefined) {
    run.link = style.link;
    run.style = PDF_STYLES.link;
  }
  return run;
}

/**
 * A link in the PDF: an allowed address clickable, any other keeping only its words.
 *
 * @param node - the Markdown link
 * @param style - the look around it
 * @returns its runs
 */
function linkToPdf(node: Link, style: RunStyle): ContentText[] {
  if (!isAllowedLink(node.url)) {
    // A refused link: the words stay, the address goes.
    const text = plainTextOf(node);
    return text === '' ? [] : [textRun(text, style)];
  }
  // Only allowed addresses become clickable (CLAUDE.md rule 8); the words keep their look.
  const words = inlineToPdf(node.children, { ...style, link: node.url });
  return words.length > 0 ? words : [textRun(node.url, { ...style, link: node.url })];
}

/**
 * Inline content to pdfmake runs: text with its bold and italic, line breaks and links.
 *
 * @param nodes - the inline Markdown nodes
 * @param style - the look around them
 * @returns the runs, in order
 */
export function inlineToPdf(nodes: PhrasingContent[], style: RunStyle): ContentText[] {
  const result: ContentText[] = [];
  for (const node of nodes) {
    if (node.type === 'text') {
      result.push(textRun(node.value, style));
    } else if (node.type === 'strong') {
      result.push(...inlineToPdf(node.children, { ...style, bold: true }));
    } else if (node.type === 'emphasis') {
      result.push(...inlineToPdf(node.children, { ...style, italics: true }));
    } else if (node.type === 'link') {
      result.push(...linkToPdf(node, style));
    } else if (node.type === 'break') {
      result.push({ text: '\n' });
    } else if (node.type === 'footnoteReference') {
      // A footnote's number (BOOKS-D05b): small and raised; its note is listed under the chapter.
      result.push({ text: node.identifier, sup: true });
    } else {
      // A refused link, inline code, raw HTML: the words stay, the rest goes.
      const text = plainTextOf(node);
      if (text !== '') result.push(textRun(text, style));
    }
  }
  return result;
}

/** A paragraph of runs, with the gap after it that every body paragraph has. */
export function paragraph(runs: ContentText[], style?: string): Content {
  return { text: runs, style, margin: [0, 0, 0, 8] };
}
