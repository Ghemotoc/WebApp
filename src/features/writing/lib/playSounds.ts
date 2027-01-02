/**
 * Sound and Music, the two kinds of line that an audio drama has beside a play's (S1-E3-26; board
 * D35).
 *
 * In the editor such a line is a block of its own (playSound): its word ("Sound"), which is not
 * typed but comes with the block, and what is heard. In the stored text it is a paragraph that
 * starts with the word in bold brackets, `**[Sound]** Three knocks.` (chapter-bracket-names.ts
 * says why). The word is in the story's language, because readers see it.
 * Who uses it: editorExtensions.ts (the block), playDocument.ts (load, save, paste and the names
 * that are suggested), playCommands.ts and playMode.ts (buttons and keys), and usePlayCaret.
 */
import { Node } from '@tiptap/core';
import type { EditorState } from '@tiptap/pm/state';

import { bracketNameOf } from '@/lib/chapter-bracket-names';
import { soundKindOf, soundKinds, type LayoutWords, type SoundKind } from '@/lib/layout-words';

import type { EditorNode } from './chapterMarkdown';

/** The block's name in the editor's document. */
export const PLAY_SOUND_NODE = 'playSound';

/** What the play editor knows about sound: the story's words, and whether its genre has it. */
export interface SoundSettings {
  /** True when the story's genre is Audio drama: "SOUND:" becomes a line of sound only there. */
  isAudioDrama: boolean;
  words: LayoutWords;
}

/** A text attribute of an element, '' when it has none. */
function attributeOf(element: HTMLElement, name: string): string {
  return element.getAttribute(name) ?? '';
}

/** A line of sound or music: the word, which can't be typed in, and what is heard. */
export const PlaySoundNode = Node.create({
  name: PLAY_SOUND_NODE,
  group: 'block',
  content: 'inline*',
  defining: true,
  addAttributes() {
    return {
      kind: {
        default: 'sound',
        parseHTML: (element) => soundKindOf(attributeOf(element, 'data-play-sound')) ?? 'sound',
        renderHTML: ({ kind }) => ({ 'data-play-sound': String(kind) }),
      },
      word: {
        default: 'Sound',
        parseHTML: (element) => attributeOf(element, 'data-word'),
        renderHTML: ({ word }) => ({ 'data-word': String(word) }),
      },
    };
  },
  parseHTML() {
    return [{ tag: 'div[data-play-sound]', contentElement: 'p' }];
  },
  renderHTML({ node, HTMLAttributes }) {
    const word = String(node.attrs.word);
    return [
      'div',
      { class: 'tmc-play-sound', ...HTMLAttributes },
      ['span', { class: 'tmc-play-sound-word', contenteditable: 'false' }, word],
      ['p', { class: 'tmc-play-sound-text' }, 0],
    ];
  },
});

/** True for one of the two kinds of line. */
export function isSoundKind(kind: string | null): kind is SoundKind {
  return soundKinds.some((soundKind) => soundKind === kind);
}

/** A line of sound or music in the editor's document. */
export function soundNode(kind: SoundKind, word: string, content: EditorNode[]): EditorNode {
  const line: EditorNode = { type: PLAY_SOUND_NODE, attrs: { kind, word } };
  return content.length === 0 ? line : { ...line, content };
}

/** The words after "[Sound]" without the space between them, which belongs to neither. */
function withoutFirstSpace(words: EditorNode[]): EditorNode[] {
  const [next, ...others] = words;
  if (next?.type !== 'text') return words;
  const text = (next.text ?? '').trimStart();
  return text === '' ? others : [{ ...next, text }, ...others];
}

/** True for words in bold. */
function isBold(node: EditorNode): boolean {
  return node.marks?.some((mark) => mark.type === 'bold') === true;
}

/**
 * A stored paragraph as a line of sound or music.
 *
 * @param paragraph - a top-level paragraph of the editor's document
 * @returns the block, or null when it doesn't start with "[Sound]" or "[Music]" in bold
 */
export function storedSound(paragraph: EditorNode): EditorNode | null {
  const [first, ...rest] = paragraph.content ?? [];
  if (first === undefined || !isBold(first)) return null;
  const word = bracketNameOf(first.text ?? '');
  const kind = word === null ? null : soundKindOf(word);
  return word === null || kind === null ? null : soundNode(kind, word, withoutFirstSpace(rest));
}

/**
 * A line of sound or music as the text stores it.
 *
 * @param node - a playSound block
 * @returns the words of its paragraph; none for a line that says nothing yet
 */
export function soundContent(node: EditorNode): EditorNode[] {
  const content = node.content ?? [];
  if (content.length === 0) return [];
  const word = typeof node.attrs?.word === 'string' ? node.attrs.word : '';
  return [
    { type: 'text', text: `[${word}]`, marks: [{ type: 'bold' }] },
    { type: 'text', text: ' ' },
    ...content,
  ];
}

/**
 * The kind of line a typed or pasted name makes ("SOUND:", "SFX:", "MUSIC:").
 *
 * @param name - the words before the colon
 * @param settings - only an audio drama reads them so: in another play Music can be a character
 * @returns sound or music, or null for a character's name
 */
export function typedSoundKind(name: string, settings: SoundSettings): SoundKind | null {
  return settings.isAudioDrama ? soundKindOf(name) : null;
}

/**
 * Whether the play has the Sound and Music buttons: its genre is Audio drama, or it already has
 * such a line, so an older one keeps them after the genre changes.
 *
 * @param state - the editor's state
 * @param settings - the story's genre and words
 * @returns true when it does
 */
export function hasSoundLines(state: EditorState, settings: SoundSettings): boolean {
  let hasSound = settings.isAudioDrama;
  state.doc.forEach((node) => {
    if (node.type.name === PLAY_SOUND_NODE) hasSound = true;
  });
  return hasSound;
}
