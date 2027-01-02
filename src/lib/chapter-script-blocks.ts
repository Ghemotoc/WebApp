/**
 * Reads the six kinds of line out of a film script's stored text (S1-E3-25), for the editor, the
 * reader and the Word and PDF files, so every place reads a script the same way.
 *
 * A script is stored as ordinary Markdown (CLAUDE.md rule 8), so a change of layout keeps every
 * word and search and screen readers read normal words:
 * - a scene is a heading 3 (`### INT. KITCHEN - NIGHT`), a transition a heading 2 (`## CUT TO:`);
 * - a character is a paragraph whose words are all bold (`**Mara**`);
 * - dialogue is a quote (`> I can't.`); a quote that opens with "(" is "how it is said";
 * - any other paragraph is action.
 * The page shows names, scenes and transitions in capitals; the text keeps them as typed.
 * Who uses it: writing/lib/scriptDocument.ts, reading/lib/filmScript.ts, lib/word and lib/pdf.
 * What it calls: nothing.
 */
import type { Paragraph, PhrasingContent, RootContent } from 'mdast';

/** The six kinds of line a film script has, in the order the editor's buttons show them. */
export const SCRIPT_KINDS = [
  'scene',
  'action',
  'character',
  'bracket',
  'dialogue',
  'transition',
] as const;

/** One kind of line: "bracket" is how a speech is said, "(quietly)". */
export type ScriptKind = (typeof SCRIPT_KINDS)[number];

/** True when a quote's words say how a speech is spoken: they open with a bracket. */
export function isBracketLine(words: string): boolean {
  return words.trimStart().startsWith('(');
}

/**
 * The kind of a top-level piece from what it is and what its words look like.
 *
 * @param shape - the piece: its heading level (0 for no heading), whether it sits in a quote,
 *   whether every word is bold, and its words
 * @returns the kind of line
 */
export function scriptKindOf(shape: {
  headingLevel: number;
  isQuoted: boolean;
  isAllBold: boolean;
  words: string;
}): ScriptKind {
  // Step 1: the headings are the scene (3 and deeper) and the transition (2 and 1).
  if (shape.headingLevel > 0) return shape.headingLevel >= 3 ? 'scene' : 'transition';
  // Step 2: a quote is a speech, or how it is said.
  if (shape.isQuoted) return isBracketLine(shape.words) ? 'bracket' : 'dialogue';
  // Step 3: a paragraph all in bold names who speaks; anything else is action.
  return shape.isAllBold && shape.words.trim() !== '' ? 'character' : 'action';
}

/** One line of a script read from the Markdown tree: its kind and its inline content. */
export interface ScriptPiece {
  kind: ScriptKind;
  content: PhrasingContent[];
}

/** The words of an inline node, joined. */
function wordsOf(node: PhrasingContent): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  return 'children' in node ? node.children.map(wordsOf).join('') : '';
}

/** A paragraph as a line: a name loses its bold (the file draws it in capitals). */
function paragraphPiece(paragraph: Paragraph, isQuoted: boolean): ScriptPiece | null {
  // A paragraph with a picture or a card is left to the prose rules.
  if (paragraph.children.some((child) => child.type === 'image')) return null;
  const parts = paragraph.children.filter((child) => wordsOf(child).trim() !== '');
  const kind = scriptKindOf({
    headingLevel: 0,
    isQuoted,
    isAllBold: parts.length > 0 && parts.every((child) => child.type === 'strong'),
    words: paragraph.children.map(wordsOf).join(''),
  });
  if (kind !== 'character') return { kind, content: paragraph.children };
  const content = paragraph.children.flatMap((child) =>
    child.type === 'strong' ? child.children : [child],
  );
  return { kind, content };
}

/**
 * A script's top-level piece as its lines.
 *
 * @param node - a top-level node of a script chapter's Markdown tree
 * @returns the lines, or null for a list, a picture or anything else (the prose rules draw it)
 */
export function scriptPiecesOf(node: RootContent): ScriptPiece[] | null {
  if (node.type === 'heading') {
    const kind = scriptKindOf({
      headingLevel: node.depth,
      isQuoted: false,
      isAllBold: false,
      words: '',
    });
    return [{ kind, content: node.children }];
  }
  if (node.type === 'paragraph') {
    const piece = paragraphPiece(node, false);
    return piece === null ? null : [piece];
  }
  if (node.type !== 'blockquote') return null;
  const pieces = node.children.map((child) =>
    child.type === 'paragraph' ? paragraphPiece(child, true) : null,
  );
  return pieces.every((piece) => piece !== null) ? (pieces as ScriptPiece[]) : null;
}
