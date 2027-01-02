/**
 * A chapter's inline text (bold, italic, links, line breaks, footnote numbers) as Word runs, for
 * the shared Word builder (story S1-E13-02; moved out of chapterTextToWord.ts in bundle LAYOUTS-5
 * so the play and poem layouts, layoutsToWord.ts, draw their words the same way).
 * Who calls it: chapterTextToWord() and layoutsToWord.ts. What it calls: the docx library and the
 * shared link check.
 */
import { ExternalHyperlink, FootnoteReferenceRun, TextRun, type ParagraphChild } from 'docx';
import type { Link, Nodes as MarkdownNode, PhrasingContent } from 'mdast';

import { isAllowedLink } from '@/lib/safe-links';

/** The look of a run of text, carried down through bold, italic and links. */
export interface RunStyle {
  bold: boolean;
  italics: boolean;
  /** Word's character style: "Hyperlink" inside a link, none elsewhere. */
  characterStyle?: string;
  /** Drawn in capitals while the words stay as typed (a play's acts, LAYOUTS-5). */
  allCaps?: boolean;
  /** Set only for a film script, printed in Courier 12 (S1-E3-25): the font and half-points. */
  font?: string;
  size?: number;
}

/** Plain text: neither bold nor italic. */
export const plainStyle: RunStyle = { bold: false, italics: false };

/** Text from a node, flattened, for the pieces we don't keep (code, raw HTML). */
export function plainTextOf(node: MarkdownNode): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  if ('children' in node) return node.children.map((child) => plainTextOf(child)).join('');
  return '';
}

/** One run of text in the given look. */
export function textRun(text: string, style: RunStyle): TextRun {
  return new TextRun({
    text,
    bold: style.bold,
    italics: style.italics,
    style: style.characterStyle,
    allCaps: style.allCaps,
    font: style.font,
    size: style.size,
  });
}

/**
 * A link in Word: an allowed address as a real hyperlink, any other keeping only its words.
 *
 * @param node - the Markdown link
 * @param style - the look around it
 * @returns the hyperlink, or the plain runs
 */
function linkToWord(node: Link, style: RunStyle): ParagraphChild[] {
  if (!isAllowedLink(node.url)) {
    // A refused link: the words stay, the address goes.
    const text = plainTextOf(node);
    return text === '' ? [] : [textRun(text, style)];
  }
  // Word's Hyperlink style gives the words their link colour and underline.
  const words = inlineToWord(node.children, { ...style, characterStyle: 'Hyperlink' });
  const children =
    words.length > 0 ? words : [textRun(node.url, { ...style, characterStyle: 'Hyperlink' })];
  return [new ExternalHyperlink({ link: node.url, children })];
}

/**
 * Inline content to Word runs: text with its bold and italic, line breaks and links.
 *
 * @param nodes - the inline Markdown nodes
 * @param style - the look around them
 * @returns the runs and links, in order
 */
export function inlineToWord(nodes: PhrasingContent[], style: RunStyle): ParagraphChild[] {
  const result: ParagraphChild[] = [];
  for (const node of nodes) {
    if (node.type === 'text') {
      result.push(textRun(node.value, style));
    } else if (node.type === 'strong') {
      result.push(...inlineToWord(node.children, { ...style, bold: true }));
    } else if (node.type === 'emphasis') {
      result.push(...inlineToWord(node.children, { ...style, italics: true }));
    } else if (node.type === 'link') {
      result.push(...linkToWord(node, style));
    } else if (node.type === 'break') {
      result.push(new TextRun({ break: 1 }));
    } else if (node.type === 'footnoteReference') {
      // A footnote (BOOKS-D05b): Word draws the raised number and puts the note at the page's foot.
      result.push(new FootnoteReferenceRun(Number(node.identifier)));
    } else {
      // A refused link, inline code, raw HTML: the words stay, the rest goes.
      const text = plainTextOf(node);
      if (text !== '') result.push(textRun(text, style));
    }
  }
  return result;
}
