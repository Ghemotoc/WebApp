/**
 * Puts a step's visual blocks between the paragraphs of its text (story S1-E11-126; the rule is in
 * "Guide blocks: the final names", Quinn, 28 Dec 2026).
 *
 * A block says after which paragraph it stands: 0 is before the text, and without a number, or with one
 * past the end, it stands after the last. Paragraphs are split at empty lines, and a list counts as
 * one, whatever lines stand between its items.
 * Who calls it: GuideStepBody. What it calls: nothing.
 */
import type { GuideBlock } from '@/schemas/guideBlocks';

/** One piece of a step: some of its text, or a block. */
export type GuideStepPart =
  { kind: 'text'; markdown: string } | { kind: 'block'; block: GuideBlock };

/** A line that belongs to a list: "- an item", "2. an item", or a line set in under one. */
const listItem = /^\s{0,3}(?:[-*+]|\d+[.)])\s/;
const setInLine = /^(?: {2,}|\t)/;

/**
 * Splits a step's text into its paragraphs.
 *
 * @param body - the text, in Markdown
 * @returns the paragraphs in order; a list is one of them
 */
export function paragraphsOf(body: string): string[] {
  const paragraphs: string[] = [];
  let isInList = false;
  for (const piece of body.split(/\n\s*\n/)) {
    if (piece.trim() === '') continue;
    // A piece goes on with the list before it when it is another item or is set in under one.
    const isItem = listItem.test(piece);
    const goesOn: boolean = isInList && (isItem || setInLine.test(piece));
    const last = paragraphs.length - 1;
    if (goesOn) paragraphs[last] = `${paragraphs[last]}\n\n${piece}`;
    else paragraphs.push(piece);
    isInList = isItem || goesOn;
  }
  return paragraphs;
}

/**
 * The step's text and blocks in the order a reader meets them.
 *
 * @param body - the step's text, in Markdown
 * @param blocks - its blocks; two at the same place keep their order
 * @returns the pieces; neighboring paragraphs stay one piece of text
 */
export function guideStepParts(body: string, blocks: readonly GuideBlock[]): GuideStepPart[] {
  // Step 1: a step without blocks is its text, as it always was.
  if (blocks.length === 0) return [{ kind: 'text', markdown: body }];
  const paragraphs = paragraphsOf(body);
  const placeOf = (block: GuideBlock) =>
    Math.min(block.afterParagraph ?? paragraphs.length, paragraphs.length);
  // Step 2: at every place, first the text since the last block, then the blocks there.
  const parts: GuideStepPart[] = [];
  let textFrom = 0;
  for (let place = 0; place <= paragraphs.length; place += 1) {
    const here = blocks.filter((block) => placeOf(block) === place);
    const isLastPlace = place === paragraphs.length;
    if (here.length === 0 && !isLastPlace) continue;
    const markdown = paragraphs.slice(textFrom, place).join('\n\n');
    if (markdown !== '') parts.push({ kind: 'text', markdown });
    parts.push(...here.map((block) => ({ kind: 'block' as const, block })));
    textFrom = place;
  }
  return parts;
}
