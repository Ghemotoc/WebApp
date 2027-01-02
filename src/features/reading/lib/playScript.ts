/**
 * playScript: a rehype plugin that draws a play the way a script is printed (bundle LAYOUTS-3;
 * board B16-ReaderPlay).
 *
 * A play is stored as ordinary Markdown (LAYOUTS-2, src/features/writing/lib/playDocument.ts):
 * - a speech is a paragraph that starts with the speaker's name in bold and a colon,
 *   `**MARA:** Eleven. Twelve.`;
 * - a stage direction is a paragraph whose words are all in italics, `*She counts the floors.*`;
 * - acts are headings 2 and scenes headings 3.
 * This plugin turns each top-level speech into a row of two parts, the name
 * (<span class="tmc-play-who">) and the line (<span class="tmc-play-line">), so the `.tmc-play`
 * styles in src/styles/index.css can put the names in a column at the left (above the line on
 * phones). A direction gets `tmc-play-direction`, its words no longer wrapped in <em> (the class
 * draws it in italics); the first direction straight after an act or scene heading, which sets the
 * scene, also gets `tmc-play-setting` and is centred. The colon after a name stays in the text,
 * hidden from sight, so a screen reader still reads "Mara: Eleven. Twelve."
 * In an audio drama (S1-E3-26, board D35) a paragraph that starts with "[Sound]" or "[Music]" in
 * bold stands on a soft box (`tmc-play-sound`): its word with an icon in the names' column, then
 * what is heard. No earlier play has such a paragraph, so those don't change.
 * Only the paragraph's class and children change: its block marks (data-block, the shared-passage
 * highlight, lib/numberBlocks.ts) stay, so links to a spot and paragraph comments still match.
 * Paragraphs that hold a picture or a card, and anything that is neither a speech nor a
 * direction, are left alone.
 * Who uses it: ChapterText (src/features/reading/components/), for chapters whose layout is 'play'.
 */
import type { Element, ElementContent, Root, RootContent } from 'hast';

import { bracketNameOf } from '@/lib/chapter-bracket-names';
import { soundKindOf } from '@/lib/layout-words';

/** The longest name a speech may have (the cast's limit, src/schemas/playCast.ts). */
const MAXIMUM_NAME_LENGTH = 40;

/** A speech split into its parts. */
export interface SpeechParts {
  /** The speaker's name, without the colon. */
  name: string;
  /** What follows the name, as it was written. */
  line: ElementContent[];
}

/**
 * The words inside a piece of the tree, joined.
 *
 * @param node - an element or text
 * @returns its text
 */
function textOf(node: ElementContent): string {
  if (node.type === 'text') return node.value;
  if (node.type !== 'element') return '';
  return node.children.map(textOf).join('');
}

/**
 * Takes a given number of characters off the start of a line's first text (the colon after a
 * name written as `**MARA**: …`), and the spaces that follow.
 *
 * @param line - the line's content
 * @param count - how many characters to drop from its first text
 * @returns the line without them
 */
function dropLeading(line: ElementContent[], count: number): ElementContent[] {
  const [first, ...rest] = line;
  if (first === undefined || first.type !== 'text') return line;
  const value = first.value.slice(count).replace(/^\s+/, '');
  return value === '' ? rest : [{ type: 'text', value }, ...rest];
}

/**
 * Reads a paragraph as a speech: it starts with a name in bold, with the colon either inside the
 * bold (`**MARA:**`) or straight after it (`**MARA**:`), the same two forms the editor reads.
 *
 * @param paragraph - a top-level paragraph
 * @returns the name and the line, or null when the paragraph isn't a speech
 */
export function speechParts(paragraph: Element): SpeechParts | null {
  // Step 1: the paragraph must open with bold text.
  const [first, ...rest] = paragraph.children;
  if (first === undefined || first.type !== 'element' || first.tagName !== 'strong') return null;
  const bold = textOf(first).trim();
  // Step 2: the colon sits inside the bold, or opens the text after it.
  let name: string;
  let line: ElementContent[];
  if (bold.endsWith(':')) {
    name = bold.slice(0, -1).trim();
    line = dropLeading(rest, 0);
  } else if (rest[0]?.type === 'text' && rest[0].value.startsWith(':')) {
    name = bold;
    line = dropLeading(rest, 1);
  } else {
    return null;
  }
  // Step 3: a name has words and fits the cast's limit.
  if (name === '' || name.length > MAXIMUM_NAME_LENGTH) return null;
  return { name, line };
}

/**
 * Whether a paragraph is a stage direction: every word in it is in italics.
 *
 * @param paragraph - a top-level paragraph
 * @returns true for a direction
 */
export function isDirection(paragraph: Element): boolean {
  const parts = paragraph.children.filter((child) => textOf(child).trim() !== '');
  if (parts.length === 0) return false;
  return parts.every((child) => child.type === 'element' && child.tagName === 'em');
}

/**
 * A span with a class and its content.
 *
 * @param className - the class
 * @param children - the content
 * @returns the span
 */
function span(className: string, children: ElementContent[]): Element {
  return { type: 'element', tagName: 'span', properties: { className: [className] }, children };
}

/**
 * Rewrites a speech paragraph in place: the name in its column, the colon hidden, then the line.
 *
 * @param paragraph - the paragraph (its block marks stay)
 * @param parts - its name and line
 */
function drawSpeech(paragraph: Element, parts: SpeechParts) {
  paragraph.properties.className = ['tmc-play-say'];
  paragraph.children = [
    span('tmc-play-who', [
      { type: 'text', value: parts.name },
      span('sr-only', [{ type: 'text', value: ':' }]),
    ]),
    span('tmc-play-line', parts.line),
  ];
}

/**
 * Draws a line of sound or music (S1-E3-26): its word in the names' column, then what is heard.
 * The icon comes from the styles, by the kind; the word says it too.
 *
 * @param paragraph - a top-level paragraph
 * @returns true when the paragraph is such a line, and is changed in place
 */
export function drawSound(paragraph: Element): boolean {
  const [first, ...rest] = paragraph.children;
  if (first?.type !== 'element' || first.tagName !== 'strong') return false;
  const word = bracketNameOf(textOf(first));
  const kind = word === null ? null : soundKindOf(word);
  if (word === null || kind === null) return false;
  paragraph.properties.className = ['tmc-play-sound'];
  paragraph.properties.dataPlaySound = kind;
  paragraph.children = [
    span('tmc-play-sound-word', [
      { type: 'text', value: word },
      span('sr-only', [{ type: 'text', value: ':' }]),
    ]),
    span('tmc-play-sound-text', dropLeading(rest, 0)),
  ];
  return true;
}

/**
 * Rewrites a direction paragraph in place: the italics come from the class, so the <em> wrappers
 * are taken off and their words kept.
 *
 * @param paragraph - the paragraph
 * @param opensScene - true straight after an act or scene heading (centred)
 */
function drawDirection(paragraph: Element, opensScene: boolean) {
  paragraph.properties.className = opensScene
    ? ['tmc-play-direction', 'tmc-play-setting']
    : ['tmc-play-direction'];
  paragraph.children = paragraph.children.flatMap((child) =>
    child.type === 'element' && child.tagName === 'em' ? child.children : [child],
  );
}

/**
 * Whether a top-level part is an act or scene heading.
 *
 * @param part - a part of the tree
 * @returns true for a heading 2 or 3
 */
function isHeading(part: RootContent): boolean {
  return part.type === 'element' && (part.tagName === 'h2' || part.tagName === 'h3');
}

/**
 * The plugin itself.
 *
 * @returns the tree transformer
 */
export function playScript() {
  return (tree: Root) => {
    let afterHeading = false;
    for (const part of tree.children) {
      // Step 1: new lines between blocks don't count; a heading marks the next direction as the setting.
      if (part.type === 'text') continue;
      if (isHeading(part)) {
        afterHeading = true;
        continue;
      }
      const opensScene = afterHeading;
      afterHeading = false;
      // Step 2: only top-level paragraphs of words are speeches or directions.
      if (part.type !== 'element' || part.tagName !== 'p') continue;
      if (part.children.some((child) => child.type === 'element' && child.tagName === 'img'))
        continue;
      // Step 3: a sound or music gets its box, a speech its name column and a direction its italics.
      if (drawSound(part)) continue;
      const parts = speechParts(part);
      if (parts !== null) drawSpeech(part, parts);
      else if (isDirection(part)) drawDirection(part, opensScene);
    }
  };
}
