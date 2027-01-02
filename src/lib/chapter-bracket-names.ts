/**
 * Names in bold brackets at the start of a paragraph: how a chapter's stored text says which part
 * of a song a stanza is, and which lines of an audio drama are sound or music (S1-E3-27, S1-E3-26).
 *
 * The stored text stays ordinary Markdown, so nothing else has to change:
 * - a song: the stanza's first line is `**[Chorus]**`, its lines follow after a line break;
 * - an audio drama: a line of sound is `**[Sound]** Three knocks.`, music the same with `[Music]`.
 * Why bold AND brackets: an older poem may hold "[…]" as a line of its own, and a play may have a
 * character called Music (`**MUSIC:**`). Neither is written this way, so neither changes its look.
 * Where a layout is not known (the apps, for now), the words show as they are, in bold.
 * Who uses it: the editor (songParts.ts and playSounds.ts in src/features/writing/lib/), the
 * reader (poemStanzas.ts and playScript.ts in src/features/reading/lib/, ChapterReaderHeader) and
 * the Word and PDF files (layoutsToWord.ts, layoutsToPdf.ts).
 */
import type { Paragraph, PhrasingContent } from 'mdast';

import { soundKindOf, type SoundKind } from './layout-words';

/** The longest name in brackets, so that a whole sentence in brackets is never a name. */
export const LONGEST_BRACKET_NAME = 60;

/**
 * The name inside square brackets.
 *
 * @param text - a whole line or a whole run of bold text
 * @returns "Chorus" for "[Chorus]", or null when the text is anything else (or has no letter)
 */
export function bracketNameOf(text: string): string | null {
  const name = /^\s*\[([^[\]\n]+)\]\s*$/.exec(text)?.[1]?.trim() ?? '';
  // "[…]" and "[1]" are signs in a text, not the name of a part.
  if (!/\p{L}/u.test(name) || Array.from(name).length > LONGEST_BRACKET_NAME) return null;
  return name;
}

/** The words inside an inline node of the Markdown tree, joined. */
function textOf(node: PhrasingContent): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  return 'children' in node ? node.children.map(textOf).join('') : '';
}

/**
 * The part's name, when one line of a poem holds only that.
 *
 * @param line - the content of a stanza's first line
 * @returns the name without its brackets, or null for a line of the poem
 */
export function songPartOfLine(line: PhrasingContent[]): string | null {
  const words = line.filter((node) => textOf(node).trim() !== '');
  const [only] = words;
  return words.length === 1 && only?.type === 'strong' ? bracketNameOf(textOf(only)) : null;
}

/** A line of sound or music, read from the stored text. */
export interface SoundLine {
  kind: SoundKind;
  /** The word as the text has it, in the story's language: "Sound", "Sunet". */
  word: string;
  line: PhrasingContent[];
}

/**
 * Reads a paragraph of a play as a line of sound or music.
 *
 * @param paragraph - a top-level paragraph
 * @returns its kind, its word and what is heard, or null for anything else
 */
export function soundLineOf(paragraph: Paragraph): SoundLine | null {
  const [first, ...rest] = paragraph.children;
  if (first?.type !== 'strong') return null;
  const word = bracketNameOf(textOf(first));
  const kind = word === null ? null : soundKindOf(word);
  if (word === null || kind === null) return null;
  // The space between the word and the line belongs to neither.
  const [next, ...others] = rest;
  const line =
    next?.type === 'text' ? [{ ...next, value: next.value.trimStart() }, ...others] : rest;
  return { kind, word, line };
}

/** A name in bold brackets at the start of a paragraph, as it stands in the stored Markdown. */
const storedName = /(?:^|\n\n)\*\*\\?\[([^\n]+?)\\?\]\*\*/g;

/** Every such name in a chapter's stored text. */
function storedNames(markdown: string): string[] {
  return Array.from(markdown.matchAll(storedName), (found) => found[1] ?? '');
}

/**
 * Whether a poem is a song: one of its stanzas has a name.
 *
 * @param markdown - the chapter's stored text
 * @returns true with at least one named part
 */
export function hasSongPart(markdown: string): boolean {
  return storedNames(markdown).some((name) => bracketNameOf(`[${name}]`) !== null);
}

/**
 * Whether a play is an audio drama: it has at least one line of sound or music.
 *
 * @param markdown - the chapter's stored text
 * @returns true with at least one such line
 */
export function hasSoundLine(markdown: string): boolean {
  return storedNames(markdown).some((name) => soundKindOf(name) !== null);
}
