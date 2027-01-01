/**
 * Keeps a Word file's footnotes where they belong (story S1-E3-31; Quinn's build note 4).
 *
 * The Word reader writes a number in the text and puts the notes in one list at the very end, where
 * they would all land in the last chapter. Here each number becomes a marked place that holds its
 * note, and the list goes. insertFootnotes() later turns each place into the editor's own footnote.
 * The marks are two signs that no text uses (from Unicode's private area).
 * Who calls it: manuscriptSections.ts. What it calls: oneLineNote.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { MAXIMUM_FOOTNOTE_LENGTH, oneLineNote } from '@/lib/chapter-footnotes';

/** The signs around a footnote's number in the text. */
const PLACE_START = '\uE000';
const PLACE_END = '\uE001';

/** A marked place; the number is the note's place in the list of notes. */
const PLACE = /\uE000(\d+)\uE001/;

/**
 * Takes the two signs out of a file's own text, so that only our marks are left.
 *
 * @param html - the HTML of the file
 * @returns the HTML without them
 */
export function withoutPlaceSigns(html: string): string {
  return html.replace(/[\uE000\uE001]/g, '');
}

/**
 * Marks the place of each footnote and takes the list of notes out. Changes the document.
 *
 * @param document - the Word file's HTML, parsed
 * @returns the notes, in the order of their places
 */
export function markFootnotes(document: Document): string[] {
  const notes: string[] = [];
  const noteItems = new Set<Element>();
  for (const number of document.querySelectorAll(
    'sup > a[id^="footnote-ref-"], sup > a[id^="endnote-ref-"]',
  )) {
    const noteItem = document.getElementById(number.getAttribute('href')?.slice(1) ?? '');
    if (noteItem === null) continue;
    noteItems.add(noteItem);
    notes.push(noteText(noteItem));
    number.parentElement?.replaceWith(`${PLACE_START}${notes.length - 1}${PLACE_END}`);
  }
  // The list of notes goes only when every line in it found its place.
  for (const noteItem of noteItems) {
    const list = noteItem.parentElement;
    noteItem.remove();
    if (list?.childElementCount === 0) list.remove();
  }
  return notes;
}

/** A note's words on one line, without the arrow that leads back to the text. */
function noteText(noteItem: Element): string {
  for (const arrow of noteItem.querySelectorAll('a[href*="note-ref-"]')) arrow.remove();
  const words = Array.from(noteItem.children).map((part) => part.textContent ?? '');
  return oneLineNote(words.length === 0 ? (noteItem.textContent ?? '') : words.join(' '));
}

/** A piece of text, or the footnotes in it, as editor nodes. */
function splitAtPlaces(node: EditorNode, notes: string[]): EditorNode[] {
  const pieces = (node.text ?? '').split(PLACE);
  // split() gives words, a number, words, a number and so on.
  return pieces.flatMap((piece, index): EditorNode[] => {
    if (index % 2 === 0) return piece === '' ? [] : [{ ...node, text: piece }];
    const note = notes[Number(piece)] ?? '';
    if (note === '') return [];
    // A note longer than a footnote may be stays in the text, in brackets, so no word is lost.
    if (note.length > MAXIMUM_FOOTNOTE_LENGTH) return [{ type: 'text', text: ` (${note})` }];
    return [{ type: 'chapterFootnote', attrs: { note } }];
  });
}

/**
 * Puts the footnotes at their marked places.
 *
 * @param node - a block of the chapter
 * @param notes - the notes from markFootnotes()
 * @returns the block with its footnotes
 */
export function insertFootnotes(node: EditorNode, notes: string[]): EditorNode {
  if (node.content === undefined) return node;
  const content = node.content.flatMap((child) =>
    child.type === 'text' ? splitAtPlaces(child, notes) : [insertFootnotes(child, notes)],
  );
  return { ...node, content };
}
