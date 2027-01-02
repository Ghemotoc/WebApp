/**
 * The two converters between the stored chapter text (the Markdown subset of CLAUDE.md rule 8)
 * and the editor's document (TipTap / ProseMirror JSON), story S1-E3-02a (ADR 0005).
 *
 * Why Markdown: rule 8 names it; it exports to Word later (S1-E13-02), cuts cleanly for the
 * teaser (S1-E4-04) and searches with Postgres full text (S1-E5-04). The editor never sees
 * Markdown: it works on a document tree, and these two functions translate at the edges.
 * Allowed nodes: paragraphs, headings (levels 2 and 3), bold, italic, quote, bullet and
 * numbered lists, the scene break (* * *), links (http, https, mailto) and chapter pictures on
 * their own line, `![alt text](picture:<ID>)` (S1-E3-09, src/lib/chapter-pictures.ts), and music
 * and video cards, `![title](embed:<ID>)` (S1-E3-10, src/lib/chapter-embeds.ts), and footnotes,
 * `[The note.](footnote:)` where the note's number sits (BOOKS-D05b, src/lib/chapter-footnotes.ts),
 * which the editor holds as one chapterFootnote node (chapterFootnoteNode.ts). A play's speeches
 * and directions (LAYOUTS-2) are stored as paragraphs, `**NAME:** words` and `*words*`; the editor
 * turns them into its play blocks after this file reads them (playDocument.ts). Anything
 * else in the Markdown (raw HTML, other pictures, code) becomes plain text, so nothing
 * unexpected survives.
 *
 * Bold and italic are written by chapterMarks.ts (S1-E3-17).
 *
 * Who calls it: useChapterEditor (Markdown → document when the chapter loads; document →
 * Markdown on every save). Tests: chapterMarkdown.test.ts (a round trip for every node).
 */
import { fromMarkdown } from 'mdast-util-from-markdown';
import type { Nodes as MarkdownNode, PhrasingContent, RootContent } from 'mdast';

import { embedAddress, embedIdFromAddress } from '@/lib/chapter-embeds';
import { FOOTNOTE_ADDRESS, isFootnoteAddress, oneLineNote } from '@/lib/chapter-footnotes';
import { pictureAddress, pictureIdFromAddress } from '@/lib/chapter-pictures';
import { isAllowedLink } from '@/lib/safe-links';

import { repairOldMarks, writeStyledWords, type StyledWords } from './chapterMarks';
import { playBlockToParagraph } from './playDocument';
import { scriptLineToBlock } from './scriptDocument';

/** A mark on a run of text: bold, italic or a link. */
export interface EditorMark {
  type: 'bold' | 'italic' | 'link';
  attrs?: { href: string };
}

/** A node in the editor's document (the subset of TipTap's JSON this app uses). */
export interface EditorNode {
  type: string;
  attrs?: Record<string, unknown>;
  content?: EditorNode[];
  marks?: EditorMark[];
  text?: string;
}

// The link rule lives in src/lib/safe-links.ts so the reader shares it; re-exported here for
// the editor's code and tests.
export { isAllowedLink } from '@/lib/safe-links';

/* ---------- Markdown → document ---------- */

/** Text from a node, flattened, for the nodes we don't keep (pictures, code, raw HTML). */
function plainTextOf(node: MarkdownNode): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  if ('children' in node) return node.children.map((child) => plainTextOf(child)).join('');
  return '';
}

/** Inline content: text with its marks, breaks, and the rest flattened to text. */
function inlineToEditor(nodes: PhrasingContent[], marks: EditorMark[]): EditorNode[] {
  const result: EditorNode[] = [];
  for (const node of nodes) {
    if (node.type === 'text') {
      result.push(textNode(node.value, marks));
    } else if (node.type === 'strong') {
      result.push(...inlineToEditor(node.children, [...marks, { type: 'bold' }]));
    } else if (node.type === 'emphasis') {
      result.push(...inlineToEditor(node.children, [...marks, { type: 'italic' }]));
    } else if (node.type === 'link') {
      result.push(...linkToEditor(node, marks));
    } else if (node.type === 'break') {
      result.push({ type: 'hardBreak' });
    } else {
      // A link we refuse, inline code, a picture, raw HTML: the words stay, the rest goes.
      const text = plainTextOf(node);
      if (text !== '') result.push(textNode(text, marks));
    }
  }
  return result;
}

/**
 * A Markdown link: a footnote becomes its node, an allowed link keeps its words with the link
 * mark, and any other link keeps only its words.
 *
 * @param node - the link from the Markdown
 * @param marks - the marks around it (bold, italic)
 * @returns the editor nodes for it
 */
function linkToEditor(node: Extract<PhrasingContent, { type: 'link' }>, marks: EditorMark[]) {
  // A footnote (BOOKS-D05b): one node holding its note, never marked bold, italic or linked.
  if (isFootnoteAddress(node.url)) return [footnoteNode(plainTextOf(node))];
  // An allowed link: its words, carrying the link mark.
  if (isAllowedLink(node.url)) {
    return inlineToEditor(node.children, [...marks, { type: 'link', attrs: { href: node.url } }]);
  }
  // A link we refuse: the words stay, the address goes.
  const text = plainTextOf(node);
  return text === '' ? [] : [textNode(text, marks)];
}

/** The editor's footnote node, its note on one line (BOOKS-D05b). */
function footnoteNode(note: string): EditorNode {
  return { type: 'chapterFootnote', attrs: { note: oneLineNote(note) } };
}

/** One text node; an empty marks list is left out, as TipTap writes it. */
function textNode(text: string, marks: EditorMark[]): EditorNode {
  return marks.length === 0 ? { type: 'text', text } : { type: 'text', text, marks };
}

/** A paragraph node, or an empty one when there is nothing inside. */
function paragraph(content: EditorNode[]): EditorNode {
  return content.length === 0 ? { type: 'paragraph' } : { type: 'paragraph', content };
}

/**
 * A paragraph that is only a chapter picture becomes the editor's picture block (S1-E3-09), and
 * one that is only a music or video card becomes the card block (S1-E3-10).
 *
 * @param node - a paragraph from the Markdown
 * @returns the picture or card node, or null when the paragraph is anything else
 */
function pictureToEditor(node: Extract<RootContent, { type: 'paragraph' }>): EditorNode | null {
  const onlyChild = node.children.length === 1 ? node.children[0] : undefined;
  if (onlyChild?.type !== 'image') return null;
  const pictureId = pictureIdFromAddress(onlyChild.url);
  if (pictureId !== null) {
    return { type: 'chapterPicture', attrs: { pictureId, alt: onlyChild.alt ?? '' } };
  }
  // A music or video card is the same kind of line with an "embed:" address (S1-E3-10).
  const embedId = embedIdFromAddress(onlyChild.url);
  if (embedId === null) return null;
  return { type: 'chapterEmbed', attrs: { embedId, title: onlyChild.alt ?? '' } };
}

/** A list: bullet or numbered, each item holding blocks. */
function listToEditor(node: Extract<RootContent, { type: 'list' }>): EditorNode {
  const isOrdered = node.ordered === true;
  return {
    type: isOrdered ? 'orderedList' : 'bulletList',
    ...(isOrdered ? { attrs: { start: node.start ?? 1 } } : {}),
    content: node.children.map((item) => ({
      type: 'listItem',
      content: blocksToEditor(item.children),
    })),
  };
}

/** One block node, or null for the kinds that become plain text. */
function blockToEditor(node: RootContent): EditorNode | null {
  switch (node.type) {
    case 'paragraph':
      return pictureToEditor(node) ?? paragraph(inlineToEditor(node.children, []));
    case 'heading':
      // Level 1 is the story's own title; level 4 and deeper are too small. Both snap to 2 and 3.
      return {
        type: 'heading',
        attrs: { level: node.depth <= 2 ? 2 : 3 },
        content: inlineToEditor(node.children, []),
      };
    case 'blockquote':
      return { type: 'blockquote', content: blocksToEditor(node.children) };
    case 'list':
      return listToEditor(node);
    case 'thematicBreak':
      return { type: 'horizontalRule' };
    default:
      return null;
  }
}

/** Block content: the allowed blocks, with everything else turned into a paragraph of text. */
function blocksToEditor(nodes: RootContent[]): EditorNode[] {
  const result: EditorNode[] = [];
  for (const node of nodes) {
    const block = blockToEditor(node);
    if (block !== null) {
      result.push(block);
      continue;
    }
    // Code blocks, raw HTML, tables and the rest: their words become an ordinary paragraph.
    const text = plainTextOf(node);
    if (text.trim() !== '') result.push(paragraph([textNode(text, [])]));
  }
  return result;
}

/** Whether the parser left a star in the words that no backslash makes ordinary: a mark that failed. */
function hasFailedMark(node: MarkdownNode, markdown: string): boolean {
  if (node.type === 'text') {
    const stored = markdown.slice(node.position?.start.offset, node.position?.end.offset);
    return stored.replace(/\\./gsu, '').includes('*');
  }
  return 'children' in node && node.children.some((child) => hasFailedMark(child, markdown));
}

/** Every paragraph and heading, those in quotes and lists included. */
function linesOfText(node: MarkdownNode): MarkdownNode[] {
  if (node.type === 'paragraph' || node.type === 'heading') return [node];
  return 'children' in node ? node.children.flatMap(linesOfText) : [];
}

/**
 * Repairs the marks of a chapter saved before S1-E3-17, where "**bold **x" shows its asterisks. An
 * asterisk that a writer typed is stored as "\\*", so a bare one in the words is a mark that failed.
 *
 * @param markdown - the chapter body as saved
 * @returns the body with the marks of those paragraphs written again; the rest is untouched
 */
function repairFailedMarks(markdown: string): string {
  const failed = linesOfText(fromMarkdown(markdown)).filter((line) =>
    hasFailedMark(line, markdown),
  );
  // From the last to the first, so that the earlier places stay right.
  return failed.reduceRight((body, line) => {
    const start = line.position?.start.offset ?? 0;
    const end = line.position?.end.offset ?? 0;
    return body.slice(0, start) + repairOldMarks(body.slice(start, end)) + body.slice(end);
  }, markdown);
}

/**
 * Turns stored Markdown into the editor's document.
 *
 * @param markdown - the chapter body as saved (the Markdown subset; anything else is flattened)
 * @returns a TipTap document; an empty body gives one empty paragraph
 */
export function markdownToEditorDocument(markdown: string): EditorNode {
  const tree = fromMarkdown(repairFailedMarks(markdown));
  const content = blocksToEditor(tree.children);
  return { type: 'doc', content: content.length === 0 ? [{ type: 'paragraph' }] : content };
}

/* ---------- Document → Markdown ---------- */

/** Characters that would start Markdown formatting if left bare inside plain text. */
const inlineSpecials = /([\\*_`[\]<>~])/g;

/** A line start Markdown would read as a heading, quote, bullet or rule ("# ", "> ", "- "). */
const lineStartMarkers = /^(\s*)([#>+-])(?=\s|$)/;

/** A line start Markdown would read as a numbered list ("1. " or "1) "). */
const lineStartNumbers = /^(\s*)(\d+)([.)])(?=\s|$)/;

/**
 * Escapes plain text so it comes back as the same text, not as formatting.
 *
 * @param text - the words as the writer typed them
 * @returns the text with Markdown's special characters backslashed
 */
export function escapeMarkdownText(text: string): string {
  return text
    .replace(inlineSpecials, '\\$1')
    .replace(lineStartMarkers, '$1\\$2')
    .replace(lineStartNumbers, '$1$2\\$3');
}

/** The address of a text node's link, or null when it has none we allow. */
function linkOf(node: EditorNode): string | null {
  const href = node.marks?.find((mark) => mark.type === 'link')?.attrs?.href ?? '';
  return isAllowedLink(href) ? href : null;
}

/** The words of a text node, escaped, with their look. */
function styledWordsOf(node: EditorNode): StyledWords {
  const hasMark = (type: EditorMark['type']) =>
    node.marks?.some((mark) => mark.type === type) === true;
  return {
    text: escapeMarkdownText(node.text ?? ''),
    isBold: hasMark('bold'),
    isItalic: hasMark('italic'),
  };
}

/**
 * Text nodes that follow each other with the same link (or none), back to Markdown. They are written
 * together, because their marks depend on the letters beside them (chapterMarks.ts, S1-E3-17).
 */
function textRunToMarkdown(nodes: EditorNode[], link: string | null): string {
  const words = writeStyledWords(nodes.map(styledWordsOf));
  return link === null ? words : `[${words}](${link})`;
}

/** Adds a link or a footnote. A "!" just before it would make it a picture, so it is escaped. */
function withBracketAfter(before: string, bracket: string): string {
  return before.endsWith('!') ? `${before.slice(0, -1)}\\!${bracket}` : before + bracket;
}

/** Splits inline nodes into groups: text nodes with the same link together, anything else alone. */
function inlineGroups(nodes: EditorNode[]): EditorNode[][] {
  const groups: EditorNode[][] = [];
  for (const node of nodes) {
    const before = groups.at(-1);
    const isSameText =
      node.type === 'text' && before?.[0]?.type === 'text' && linkOf(before[0]) === linkOf(node);
    if (isSameText) before.push(node);
    else groups.push([node]);
  }
  return groups;
}

/** Inline content back to Markdown. */
function inlineToMarkdown(nodes: EditorNode[] = []): string {
  let result = '';
  for (const group of inlineGroups(nodes)) {
    const [node] = group;
    if (node?.type === 'hardBreak') {
      result += '  \n';
    } else if (node?.type === 'text') {
      const link = linkOf(node);
      const words = textRunToMarkdown(group, link);
      result = link === null ? result + words : withBracketAfter(result, words);
    } else if (node?.type === 'chapterFootnote') {
      result = withBracketAfter(result, footnoteToMarkdown(node));
    }
  }
  return result;
}

/**
 * A footnote back to Markdown: `[The note.](footnote:)`, the note on one line with its Markdown
 * characters escaped, so it can't become a link or formatting (BOOKS-D05b).
 *
 * @returns the footnote, or '' for an empty note (a number without a note is dropped)
 */
function footnoteToMarkdown(node: EditorNode): string {
  const note = typeof node.attrs?.note === 'string' ? oneLineNote(node.attrs.note) : '';
  if (note === '') return '';
  return `[${escapeMarkdownText(note)}](${FOOTNOTE_ADDRESS})`;
}

/** Indents every line of a block, for list items and quotes. */
function indentLines(text: string, firstPrefix: string, restPrefix: string): string {
  return text
    .split('\n')
    .map((line, index) => (index === 0 ? firstPrefix : restPrefix) + line)
    .join('\n');
}

/** One block back to Markdown, or null for a node kind the document never holds. */
function blockToMarkdown(node: EditorNode): string | null {
  switch (node.type) {
    case 'paragraph':
      return inlineToMarkdown(node.content);
    case 'heading':
      return `${'#'.repeat(node.attrs?.level === 2 ? 2 : 3)} ${inlineToMarkdown(node.content)}`;
    case 'blockquote':
      return indentLines(blocksToMarkdown(node.content), '> ', '> ');
    case 'bulletList':
    case 'orderedList':
      return listToMarkdown(node);
    case 'horizontalRule':
      return '* * *';
    default:
      return mediaToMarkdown(node);
  }
}

/**
 * A picture or a card back to Markdown (S1-E3-09, S1-E3-10), or a play's speech or direction,
 * which is stored as a paragraph (LAYOUTS-2, playDocument.ts), or a script's line (S1-E3-25).
 *
 * @returns the Markdown, or null for any other node
 */
function mediaToMarkdown(node: EditorNode): string | null {
  if (node.type === 'chapterPicture') return pictureToMarkdown(node);
  if (node.type === 'chapterEmbed') return embedToMarkdown(node);
  // A script's line is a heading, a quote or a paragraph (S1-E3-25, scriptDocument.ts).
  if (node.type === 'scriptLine') return blockToMarkdown(scriptLineToBlock(node));
  // An audio drama's sound or music (S1-E3-26) goes the same way.
  if (['playSpeech', 'playDirection', 'playSound'].includes(node.type)) {
    return inlineToMarkdown(playBlockToParagraph(node).content);
  }
  return null;
}

/** The editor's picture block back to Markdown, or null for one without a well-formed ID. */
function pictureToMarkdown(node: EditorNode): string | null {
  const pictureId = typeof node.attrs?.pictureId === 'string' ? node.attrs.pictureId : '';
  const alt = typeof node.attrs?.alt === 'string' ? node.attrs.alt : '';
  return chapterPictureMarkdown(pictureId, alt);
}

/**
 * A chapter picture as the text stores it: `![alt text](picture:<ID>)` on its own line, the alt
 * text on one line with its Markdown characters escaped (S1-E3-09). Also written for the pictures
 * of a recipe or how-to (layoutPictureMarkdown.ts, S1-E3-14).
 *
 * @param pictureId - the picture's ID
 * @param alt - its alt text, as typed
 * @returns the line, or null for a picture without a well-formed ID (it is dropped)
 */
export function chapterPictureMarkdown(pictureId: string, alt: string): string | null {
  if (pictureIdFromAddress(pictureAddress(pictureId)) === null) return null;
  const oneLineAlt = alt.replace(/\s+/g, ' ').trim();
  return `![${escapeMarkdownText(oneLineAlt)}](${pictureAddress(pictureId)})`;
}

/**
 * A music or video card back to Markdown: `![title](embed:<ID>)` on its own line, the title on
 * one line with its Markdown characters escaped (S1-E3-10).
 *
 * @returns the line, or null for a card without a well-formed ID (it is dropped)
 */
function embedToMarkdown(node: EditorNode): string | null {
  const embedId = typeof node.attrs?.embedId === 'string' ? node.attrs.embedId : '';
  if (embedIdFromAddress(embedAddress(embedId)) === null) return null;
  const title = typeof node.attrs?.title === 'string' ? node.attrs.title : '';
  const oneLineTitle = title.replace(/\s+/g, ' ').trim();
  return `![${escapeMarkdownText(oneLineTitle)}](${embedAddress(embedId)})`;
}

/** Block content back to Markdown, blocks separated by a blank line. */
function blocksToMarkdown(nodes: EditorNode[] | undefined): string {
  const blocks: string[] = [];
  for (const node of nodes ?? []) {
    const block = blockToMarkdown(node);
    if (block !== null) blocks.push(block);
  }
  return blocks.join('\n\n');
}

/** A list: "- item" or "1. item", with a multi-block item indented under its marker. */
function listToMarkdown(list: EditorNode): string {
  const start = typeof list.attrs?.start === 'number' ? list.attrs.start : 1;
  return (list.content ?? [])
    .map((item, index) => {
      const marker = list.type === 'orderedList' ? `${start + index}. ` : '- ';
      return indentLines(blocksToMarkdown(item.content), marker, ' '.repeat(marker.length));
    })
    .join('\n');
}

/**
 * Turns the editor's document into the Markdown that is stored.
 *
 * @param document - the TipTap document
 * @returns the Markdown subset, trimmed; an empty document gives ''
 */
export function editorDocumentToMarkdown(document: EditorNode): string {
  return blocksToMarkdown(document.content).trim();
}

/** The text of a node and its children, blocks separated by a blank line. */
function plainTextOfEditorNode(node: EditorNode): string {
  if (node.type === 'text') return node.text ?? '';
  if (node.type === 'hardBreak') return '\n';
  if (node.type === 'horizontalRule') return '* * *';
  // A picture or a card has no words of its own to compare (S1-E3-09, S1-E3-10); a footnote's
  // words are left out as the editor's own text leaves them out (BOOKS-D05b).
  if (['chapterPicture', 'chapterEmbed', 'chapterFootnote'].includes(node.type)) return '';
  const parts = (node.content ?? []).map(plainTextOfEditorNode);
  const isInline = (node.content ?? []).every(
    (child) => child.type === 'text' || child.type === 'hardBreak',
  );
  return parts.join(isInline ? '' : '\n\n');
}

/**
 * The words of a stored chapter without its Markdown marks, for reading two versions side by
 * side (the compare dialog, S1-E3-02b).
 *
 * @param markdown - the chapter body as saved
 * @returns plain text, paragraphs separated by a blank line
 */
export function markdownToPlainText(markdown: string): string {
  return plainTextOfEditorNode(markdownToEditorDocument(markdown)).trim();
}
