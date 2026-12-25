/**
 * Bold and italic for the chapter editor, with safer typing shortcuts (story S1-E3-22, the
 * quality check of 25 Dec 2026).
 *
 * TipTap turns "*word*" into italics and "**word**" into bold as the writer types or pastes. Its
 * own patterns allow a space just inside the signs, so "7 * 8 * 9" lost its asterisks and " 8 "
 * became italic. The rule here is Markdown's own: the signs touch the words on both sides.
 * Everything else (the buttons, Ctrl+B and Ctrl+I, pasted formatting) is TipTap's, unchanged.
 * Who uses it: chapterEditorExtensions() (editorExtensions.ts).
 */
import { markInputRule, markPasteRule } from '@tiptap/core';
import { Bold } from '@tiptap/extension-bold';
import { Italic } from '@tiptap/extension-italic';

/** The signs that start and end each look, as the patterns below need them. */
const boldSigns = [
  { sign: '\\*\\*', character: '*' },
  { sign: '__', character: '_' },
];
const italicSigns = [
  { sign: '\\*', character: '*' },
  { sign: '_', character: '_' },
];

/** One way to write a look: its sign as a pattern, and the character it is made of. */
interface EmphasisSign {
  sign: string;
  character: string;
}

/**
 * The pattern for words between two signs, after a space or at the start of the text. The first
 * and the last character inside the signs are never spaces. Group 1 is the words with their
 * signs and group 2 the words alone, as markInputRule() and markPasteRule() read them.
 *
 * @param emphasis - the sign and its character
 * @returns the pattern's source, without an end
 */
function wordsBetween({ sign, character }: EmphasisSign): string {
  const notSign = `[^${character}]`;
  const notSignOrSpace = `[^${character}\\s]`;
  return `(?:^|\\s)(${sign}(${notSignOrSpace}(?:${notSign}*${notSignOrSpace})?)${sign})`;
}

/** While typing, the words end where the caret is. */
const typedPattern = (emphasis: EmphasisSign) => new RegExp(`${wordsBetween(emphasis)}$`);

/** In a pasted text they can stand anywhere, but not right before another of the same sign. */
const pastedPattern = (emphasis: EmphasisSign) =>
  new RegExp(`${wordsBetween(emphasis)}(?!${emphasis.sign})`, 'g');

/** Bold: "**word**" or "__word__". */
export const ChapterBold = Bold.extend({
  addInputRules() {
    return boldSigns.map((sign) => markInputRule({ find: typedPattern(sign), type: this.type }));
  },
  addPasteRules() {
    return boldSigns.map((sign) => markPasteRule({ find: pastedPattern(sign), type: this.type }));
  },
});

/** Italic: "*word*" or "_word_". */
export const ChapterItalic = Italic.extend({
  addInputRules() {
    return italicSigns.map((sign) => markInputRule({ find: typedPattern(sign), type: this.type }));
  },
  addPasteRules() {
    return italicSigns.map((sign) => markPasteRule({ find: pastedPattern(sign), type: this.type }));
  },
});
