/**
 * filmScript: a rehype plugin that draws a film script (S1-E3-25). It reads the six kinds of line
 * the same way the editor does (src/lib/chapter-script-blocks.ts) and gives each one a class, so
 * the `.tmc-script` styles in src/styles/index.css lay them out like a script:
 * - a heading 3 is a scene and a heading 2 a transition;
 * - a quote is a speech: its paragraphs are dialogue, or how it is said when they open with "(";
 * - a paragraph all in bold names who speaks, and its bold is taken off (the class draws it);
 * - any other paragraph is action.
 * Only classes and the name's wrapper change: block marks stay, so links to a spot and paragraph
 * comments still match. The words are never changed (capitals come from the style).
 * Who uses it: ChapterText, for chapters whose layout is 'script'.
 */
import type { Element, ElementContent, Root } from 'hast';

import { scriptKindOf, type ScriptKind } from '@/lib/chapter-script-blocks';

/** The words inside a piece of the tree, joined. */
function textOf(node: ElementContent): string {
  if (node.type === 'text') return node.value;
  return node.type === 'element' ? node.children.map(textOf).join('') : '';
}

/** True when every word of a paragraph sits inside bold. */
function isAllBold(paragraph: Element): boolean {
  const parts = paragraph.children.filter((child) => textOf(child).trim() !== '');
  return (
    parts.length > 0 &&
    parts.every((child) => child.type === 'element' && child.tagName === 'strong')
  );
}

/** Adds the class of a kind of line to an element, keeping the classes it has. */
function addKind(element: Element, kind: ScriptKind) {
  const before = element.properties.className;
  const classes = Array.isArray(before) ? before : [];
  element.properties.className = [...classes, 'tmc-script-line', `tmc-script-${kind}`];
}

/** The kind of a paragraph or heading, from its shape and words. */
function kindOfElement(element: Element, isQuoted: boolean): ScriptKind {
  const level = /^h([1-6])$/.exec(element.tagName)?.[1];
  return scriptKindOf({
    headingLevel: level === undefined ? 0 : Number(level),
    isQuoted,
    isAllBold: isAllBold(element),
    words: textOf(element),
  });
}

/** Classes one paragraph or heading; a name loses its <strong> wrappers. */
function drawLine(element: Element, isQuoted: boolean) {
  const kind = kindOfElement(element, isQuoted);
  addKind(element, kind);
  if (kind !== 'character') return;
  element.children = element.children.flatMap((child) =>
    child.type === 'element' && child.tagName === 'strong' ? child.children : [child],
  );
}

/** A quote is a speech: each of its paragraphs is a line of it. */
function drawSpeech(quote: Element) {
  quote.properties.className = ['tmc-script-speech'];
  for (const child of quote.children) {
    if (child.type === 'element' && child.tagName === 'p') drawLine(child, true);
  }
}

/** True for a paragraph that holds a picture or a card, which is left as it is. */
function holdsPicture(element: Element): boolean {
  return element.children.some((child) => child.type === 'element' && child.tagName === 'img');
}

/**
 * The plugin itself.
 *
 * @returns the tree transformer
 */
export function filmScript() {
  return (tree: Root) => {
    for (const part of tree.children) {
      if (part.type !== 'element') continue;
      if (part.tagName === 'blockquote') drawSpeech(part);
      else if (/^(p|h[1-6])$/.test(part.tagName) && !holdsPicture(part)) drawLine(part, false);
    }
  };
}
