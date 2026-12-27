/**
 * Reads a chapter's stored text (the Markdown subset, ADR 0005) into the pieces a book file draws
 * (story S1-E5-31): paragraphs, headings, quotes, lists, scene breaks, a poem's stanzas, a play's
 * speeches and directions, and the footnotes.
 *
 * It follows the reader: a poem keeps every line and its indent, a play its names, and only links
 * the site allows stay links. A picture leaves its description in italics, because the rights of a
 * picture inside a classic aren't always clear (Laura, LEGAL, 26 Dec 2026), and a music or video
 * card is left out.
 * Who calls it: planBookFile(). What it calls: mdast-util-from-markdown and the shared readers of
 * footnotes, poems and plays.
 */
import { fromMarkdown } from 'mdast-util-from-markdown';
import type { Heading, Link, List, Paragraph, PhrasingContent, RootContent } from 'mdast';

import { embedIdFromAddress } from '@/lib/chapter-embeds';
import { takeFootnotes } from '@/lib/chapter-footnotes';
import { playBlockOf, poemLinesOf } from '@/lib/chapter-layout-blocks';
import { isAllowedLink } from '@/lib/safe-links';

import type { BookBlock, BookRun } from './bookFileTypes';

/** How a chapter is laid out. */
export interface BookChapterLayout {
  layout: 'prose' | 'play' | 'poem';
  /** True for a poem whose lines are centred. */
  isCentredPoem: boolean;
}

/** The look carried down through bold, italics and links. */
type RunLook = Pick<BookRun, 'isBold' | 'isItalic' | 'link'>;

/** The words of a node, for the pieces that lose their form (code, raw HTML, a refused link). */
function plainTextOf(node: RootContent | PhrasingContent): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  if (!('children' in node)) return '';
  return (node.children as (RootContent | PhrasingContent)[]).map(plainTextOf).join('');
}

/** A picture's description in italics, or nothing for a music or video card. */
function pictureRuns(address: string, description: string, look: RunLook): BookRun[] {
  if (description === '' || embedIdFromAddress(address) !== null) return [];
  return [{ ...look, text: description, isItalic: true }];
}

/** A link the site allows, with its words, or its address when it has none. */
function linkRuns(node: Link, look: RunLook): BookRun[] {
  const words = runsOf(node.children, { ...look, link: node.url });
  return words.length > 0 ? words : [{ ...look, text: node.url, link: node.url }];
}

/** Text, and the words of anything that loses its form. A new line in it is only a space. */
function wordRuns(node: PhrasingContent, look: RunLook): BookRun[] {
  const text = plainTextOf(node).replace(/\s*\n\s*/g, ' ');
  return text === '' ? [] : [{ ...look, text }];
}

/** One inline node as runs. */
function runsOfNode(node: PhrasingContent, look: RunLook): BookRun[] {
  switch (node.type) {
    case 'strong':
      return runsOf(node.children, { ...look, isBold: true });
    case 'emphasis':
      return runsOf(node.children, { ...look, isItalic: true });
    case 'break':
      return [{ text: '\n' }];
    case 'footnoteReference':
      return [{ text: node.identifier, noteNumber: Number(node.identifier) }];
    case 'image':
      return pictureRuns(node.url, node.alt ?? '', look);
    case 'link':
      return isAllowedLink(node.url) ? linkRuns(node, look) : wordRuns(node, look);
    default:
      return wordRuns(node, look);
  }
}

/**
 * Inline content as runs.
 *
 * @param nodes - the inline Markdown
 * @param look - the look around it
 * @returns the runs, in order
 */
function runsOf(nodes: PhrasingContent[], look: RunLook = {}): BookRun[] {
  return nodes.flatMap((node) => runsOfNode(node, look));
}

/** A paragraph of prose, or nothing when no words are left. */
function paragraphBlocks(node: Paragraph): BookBlock[] {
  const runs = runsOf(node.children);
  const hasWords = runs.some((run) => run.text.trim() !== '');
  return hasWords ? [{ kind: 'paragraph', runs }] : [];
}

/** A heading inside the chapter. Level 1 is the chapter's own, so the text starts at 2. */
function headingBlock(node: Heading, isCentred: boolean): BookBlock {
  return {
    kind: 'heading',
    level: node.depth <= 2 ? 2 : 3,
    isCentred,
    runs: runsOf(node.children),
  };
}

/** A list with its items; a list inside an item stays inside it. */
function listBlock(node: List): BookBlock {
  return {
    kind: 'list',
    isNumbered: node.ordered === true,
    firstNumber: node.start ?? 1,
    items: node.children.map((item) => item.children.flatMap(proseBlocks)),
  };
}

/** One piece by the prose rules. */
function proseBlocks(node: RootContent): BookBlock[] {
  if (node.type === 'paragraph') return paragraphBlocks(node);
  if (node.type === 'heading') return [headingBlock(node, false)];
  if (node.type === 'thematicBreak') return [{ kind: 'sceneBreak' }];
  if (node.type === 'blockquote') {
    return [{ kind: 'quote', blocks: node.children.flatMap(proseBlocks) }];
  }
  if (node.type === 'list') return [listBlock(node)];
  const text = plainTextOf(node);
  return text === '' ? [] : [{ kind: 'paragraph', runs: [{ text }] }];
}

/** One piece of a poem: a stanza line by line, a poem's title, or prose for the rest. */
function poemBlocks(node: RootContent, isCentred: boolean): BookBlock[] {
  if (node.type === 'heading') return [headingBlock(node, isCentred)];
  if (node.type !== 'paragraph' || node.children.some((child) => child.type === 'image')) {
    return proseBlocks(node);
  }
  const lines = poemLinesOf(node).map((line) => ({
    indentSteps: isCentred ? 0 : line.indentSteps,
    runs: runsOf(line.content),
  }));
  return [{ kind: 'stanza', isCentred, lines }];
}

/**
 * One piece of a play: a centred act or scene, a speech, a direction, or prose for the rest.
 *
 * @param node - the piece
 * @param previous - the piece before it: a direction right after a heading sets the scene
 * @returns its blocks
 */
function playBlocks(node: RootContent, previous: RootContent | undefined): BookBlock[] {
  if (node.type === 'heading') return [headingBlock(node, true)];
  const block = node.type === 'paragraph' ? playBlockOf(node) : null;
  if (block === null) return proseBlocks(node);
  if (block.kind === 'speech') {
    return [{ kind: 'speech', name: block.name, runs: runsOf(block.line) }];
  }
  return [
    {
      kind: 'direction',
      isCentred: previous?.type === 'heading',
      runs: runsOf(block.words),
    },
  ];
}

/**
 * A chapter's text as pieces.
 *
 * @param markdown - the chapter's text as get_chapter() answers it
 * @param layout - prose, a play or a poem
 * @returns the pieces in reading order, with the footnotes last
 */
export function chapterToBlocks(markdown: string, layout: BookChapterLayout): BookBlock[] {
  const tree = fromMarkdown(markdown);
  // Step 1: footnotes become numbers in the text; their words are kept for the end.
  const notes = takeFootnotes(tree);
  // Step 2: each piece by its layout's rules.
  const blocks = tree.children.flatMap((node, index) => {
    if (layout.layout === 'poem') return poemBlocks(node, layout.isCentredPoem);
    if (layout.layout === 'play') return playBlocks(node, tree.children[index - 1]);
    return proseBlocks(node);
  });
  // Step 3: the notes.
  return notes.length === 0 ? blocks : [...blocks, { kind: 'notes', notes }];
}
