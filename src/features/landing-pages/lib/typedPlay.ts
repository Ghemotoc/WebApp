/**
 * typedPlay: reads a scene as a visitor types it in the try box on the Plays page (S1-E11-92) and
 * says what each line is, the way the chapter editor does.
 *
 * It asks the editor's own pastedParagraphToPlay() about every line, so the try box and the editor
 * never disagree: "MARA: words" is a speech, a line in brackets a stage direction, "Act 1" and
 * "Scene 1" headings. Two things belong to typing, where a line may not be finished yet:
 * - an opening bracket makes a direction before the closing one is there;
 * - a name alone on its line waits, and the next line is what that person says ("type a name,
 *   press Enter and write the line").
 * Who calls it: PlayLines (through TryPlayBlock and RenameCastBlock). What it calls:
 * playDocument.ts.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { looksLikeCharacterName, pastedParagraphToPlay } from '@/features/writing/lib/playDocument';

/** One line of the scene, ready to draw. */
export type TypedPlayLine =
  | { kind: 'speech'; name: string; words: string }
  | { kind: 'direction' | 'act' | 'scene' | 'text'; words: string };

/**
 * The words of an editor node, joined.
 *
 * @param node - the node, or undefined
 * @returns its text
 */
function wordsIn(node: EditorNode | undefined): string {
  if (node === undefined) return '';
  if (node.type === 'text') return node.text ?? '';
  return (node.content ?? []).map(wordsIn).join('');
}

/**
 * Reads one line on its own, without the line before it.
 *
 * @param line - the line, trimmed and not empty
 * @returns what it is
 */
function readLine(line: string): TypedPlayLine {
  // Step 1: a bracket opens a direction, also while the visitor is still typing it.
  if (/^[([]/.test(line)) return { kind: 'direction', words: line };
  // Step 2: the editor's own reading of the line.
  const node = pastedParagraphToPlay({
    type: 'paragraph',
    content: [{ type: 'text', text: line }],
  });
  if (node.type === 'playSpeech') {
    const [name, words] = node.content ?? [];
    return { kind: 'speech', name: wordsIn(name), words: wordsIn(words).trim() };
  }
  if (node.type === 'heading') {
    return { kind: node.attrs?.level === 2 ? 'act' : 'scene', words: wordsIn(node) };
  }
  // Step 3: a name alone is a speech whose words are still to come.
  if (looksLikeCharacterName(line)) return { kind: 'speech', name: line, words: '' };
  return { kind: 'text', words: line };
}

/**
 * Reads a whole scene, one line at a time. Empty lines are skipped.
 *
 * @param scene - the text as typed or pasted
 * @returns the lines in order
 */
export function readTypedPlay(scene: string): TypedPlayLine[] {
  const lines: TypedPlayLine[] = [];
  const typedLines = scene
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line !== '');
  for (const typed of typedLines) {
    const read = readLine(typed);
    const before = lines.at(-1);
    const isWaiting = before?.kind === 'speech' && before.words === '';
    // The line after a waiting name is what that person says, unless it names somebody with a
    // colon, opens a bracket or starts an act or a scene.
    const isTheirLine = read.kind === 'text' || (read.kind === 'speech' && !typed.includes(':'));
    if (isWaiting && isTheirLine) lines[lines.length - 1] = { ...before, words: typed };
    else lines.push(read);
  }
  return lines;
}

/**
 * Gives a character a new name in every line they speak, as the editor's cast list does for the
 * open scene.
 *
 * @param lines - the scene's lines
 * @param from - the name in the scene
 * @param to - the new name; while it is empty the old one's place stays
 * @returns the lines with the new name
 */
export function renameSpeaker(
  lines: readonly TypedPlayLine[],
  from: string,
  to: string,
): TypedPlayLine[] {
  const wanted = from.trim().toLowerCase();
  return lines.map((line) =>
    line.kind === 'speech' && line.name.toLowerCase() === wanted ? { ...line, name: to } : line,
  );
}
