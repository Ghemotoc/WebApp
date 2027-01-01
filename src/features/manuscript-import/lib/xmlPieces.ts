/**
 * Reads XML as a row of tags and words, in one pass (story S1-E3-32).
 *
 * A worker has no XML reader of its own, and a manuscript needs little: which tag starts or ends,
 * its attributes and the words between. Words stay escaped ("&amp;" stays "&amp;"), so they can go
 * into HTML as they are. Every letter is looked at once, so a strange file can't make it slow.
 * Who calls it: readOpenDocument.ts, openDocumentStyles.ts and readEpub.ts. What it calls: nothing.
 */
import { ManuscriptProblem } from './manuscriptFile';

/** A tag or the words between two tags. */
export type XmlPiece =
  | { kind: 'start'; name: string; attributes: string; isEmpty: boolean }
  | { kind: 'end'; name: string }
  | { kind: 'words'; words: string };

/**
 * Writes the letters that mean something in HTML as names.
 *
 * @param text - plain text
 * @returns the same text, safe between tags and inside an attribute
 */
export function escapeHtml(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

/** The place of the ">" that ends a tag; one inside quotes doesn't. */
function endOfTag(xml: string, start: number): number {
  let quote = '';
  for (let place = start; place < xml.length; place += 1) {
    const letter = xml.charAt(place);
    if (quote !== '') {
      if (letter === quote) quote = '';
    } else if (letter === '>') {
      return place;
    } else if (letter === '"' || letter === "'") {
      quote = letter;
    }
  }
  throw new ManuscriptProblem('broken');
}

/** The place where some closing signs start; without them the file is broken. */
function placeOf(xml: string, signs: string, from: number): number {
  const place = xml.indexOf(signs, from);
  if (place === -1) throw new ManuscriptProblem('broken');
  return place;
}

/** Reads the inside of a tag. */
function readTag(inside: string): XmlPiece {
  if (inside.startsWith('/')) return { kind: 'end', name: inside.slice(1).trim() };
  const isEmpty = inside.endsWith('/');
  const tag = isEmpty ? inside.slice(0, -1) : inside;
  const nameEnd = tag.search(/\s/);
  const name = nameEnd === -1 ? tag : tag.slice(0, nameEnd);
  return { kind: 'start', name, attributes: tag.slice(name.length), isEmpty };
}

/**
 * Reads a whole part.
 *
 * @param xml - the part's text
 * @yields its tags and words in order; comments and instructions are left out
 * @throws ManuscriptProblem 'broken' when a tag never ends
 */
export function* xmlPieces(xml: string): Generator<XmlPiece> {
  let place = 0;
  while (place < xml.length) {
    const tagStart = xml.indexOf('<', place);
    const wordsEnd = tagStart === -1 ? xml.length : tagStart;
    if (wordsEnd > place) yield { kind: 'words', words: xml.slice(place, wordsEnd) };
    if (tagStart === -1) return;
    if (xml.startsWith('<!--', tagStart)) {
      place = placeOf(xml, '-->', tagStart + 4) + 3;
    } else if (xml.startsWith('<![CDATA[', tagStart)) {
      const end = placeOf(xml, ']]>', tagStart + 9);
      yield { kind: 'words', words: escapeHtml(xml.slice(tagStart + 9, end)) };
      place = end + 3;
    } else {
      const end = endOfTag(xml, tagStart + 1);
      // "<?xml …?>" and "<!DOCTYPE …>" say nothing about the text.
      if (!/[?!]/.test(xml.charAt(tagStart + 1))) yield readTag(xml.slice(tagStart + 1, end));
      place = end + 1;
    }
  }
}

/** An attribute's name and value. */
const ATTRIBUTE = /([^\s=]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g;

/**
 * The value of one attribute.
 *
 * @param attributes - what stands after the tag's name
 * @param name - the attribute's full name, such as "text:style-name"
 * @returns its value, still escaped and safe between double quotes, or ''
 */
export function attributeOf(attributes: string, name: string): string {
  // Most tags have none of it, and this is the quick way to know.
  if (!attributes.includes(name)) return '';
  for (const [, found, doubleQuoted, singleQuoted] of attributes.matchAll(ATTRIBUTE)) {
    if (found === name) return (doubleQuoted ?? singleQuoted ?? '').replace(/"/g, '&quot;');
  }
  return '';
}
