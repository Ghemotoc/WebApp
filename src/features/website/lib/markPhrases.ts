/**
 * Puts a numbered mark around chosen phrases of a Markdown text (story S1-E11-126): the marked words
 * in a writing guide's scene.
 *
 * Who calls it: CmsMarkdown, as a step between reading the Markdown and drawing it, so the marks are
 * real elements and no HTML is ever written as text (CLAUDE.md rule 8).
 * A phrase stands in its scene exactly once, letter for letter and without bold or italic signs; the
 * database checks that before a guide is published (S1-E11-125). A phrase that isn't found is left
 * out, and the text stays whole.
 */
import type { Element, ElementContent, Root, RootContent, Text } from 'hast';

/** A phrase to mark and the number its note has. */
export interface NumberedPhrase {
  phrase: string;
  number: number;
}

/** A full stop, a comma or a closing quotation mark; a dash may start a new line. */
const signsAtStart = /^[.,;:!?…'"’”»)\]]+/u;

/**
 * One phrase as a mark; CmsMarkdown draws the number after the words.
 *
 * @param mark - the phrase and its number
 * @param signsAfter - the punctuation that stands right after the phrase, which stays on its line
 * @returns the element; its title holds those signs until CmsMarkdown draws it
 */
function markOf({ phrase, number }: NumberedPhrase, signsAfter: string): Element {
  return {
    type: 'element',
    tagName: 'mark',
    properties: { id: String(number), title: signsAfter },
    children: [{ type: 'text', value: phrase }],
  };
}

/**
 * Cuts one piece of text around the phrases it holds.
 *
 * @param text - the piece
 * @param phrases - the phrases to look for
 * @returns the piece, or the words and marks that take its place
 */
function withMarks(text: Text, phrases: readonly NumberedPhrase[]): ElementContent[] {
  // Step 1: the first phrase this piece holds.
  const found = phrases.find(({ phrase }) => phrase !== '' && text.value.includes(phrase));
  if (found === undefined) return [text];
  // Step 2: the words before it and after it may hold other phrases.
  const start = text.value.indexOf(found.phrase);
  const others = phrases.filter((phrase) => phrase !== found);
  const rest = text.value.slice(start + found.phrase.length);
  const signsAfter = signsAtStart.exec(rest)?.[0] ?? '';
  const around = [text.value.slice(0, start), rest.slice(signsAfter.length)].map((value) =>
    value === '' ? [] : withMarks({ type: 'text', value }, others),
  );
  return [...(around[0] ?? []), markOf(found, signsAfter), ...(around[1] ?? [])];
}

/**
 * Marks the phrases in every piece of text under an element.
 *
 * @param parent - the page's root or an element; its children are replaced
 * @param phrases - the phrases to look for
 */
function markInside(parent: Root | Element, phrases: readonly NumberedPhrase[]): void {
  const children = parent.children as RootContent[];
  parent.children = children.flatMap((child): ElementContent[] => {
    if (child.type === 'text') return withMarks(child, phrases);
    if (child.type === 'element') markInside(child, phrases);
    return [child as ElementContent];
  });
}

/**
 * The step react-markdown runs on the text (a rehype plugin).
 *
 * @param phrases - the phrases to mark
 * @returns what changes the read text in place
 */
export function markPhrases(phrases: readonly NumberedPhrase[]) {
  return () => (root: Root) => markInside(root, phrases);
}
