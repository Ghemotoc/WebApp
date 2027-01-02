/**
 * A play's and a poem's pieces as pdfmake content, for the shared PDF builder (bundle LAYOUTS-5:
 * "Word and PDF exports keep the layouts"). It mirrors src/lib/word/layoutsToWord.ts piece by
 * piece, so a play or a poem reads the same in both files:
 * - a play's act is a centred heading in capitals, a scene a centred heading; a speech is the
 *   name in bold capitals in a column at the left beside its line; a stage direction is in
 *   italics, indented to the lines, and centred when it opens a scene; the cast is listed under
 *   "Characters" before the first play chapter;
 * - a poem's stanza keeps each line as a line, each indent step moving it a half inch in, and its
 *   lines together on one page where they fit; a centred poem centres every line and leaves the
 *   indents out; a poem title is a heading. pdfmake can't hang a wrapped line under a line's
 *   start, so a long line wraps to the line's own indent (the Word file hangs it).
 * - a song's stanza has its name over its lines (S1-E3-27), and an audio drama's sound or music has
 *   its word in the names' column (S1-E3-26).
 * Who calls it: chapterTextToPdf() and storyToPdf(). What it calls: chapter-layout-blocks.ts and
 * inlineToPdf(); it builds plain objects and never loads pdfmake itself.
 */
import type { Content, ContentText } from 'pdfmake/interfaces';
import type { Heading, PhrasingContent, RootContent } from 'mdast';

import { songPartOfLine, soundLineOf } from '@/lib/chapter-bracket-names';
import { playBlockOf, poemLinesOf, type PoemLine } from '@/lib/chapter-layout-blocks';
import { scriptPiecesOf, type ScriptKind, type ScriptPiece } from '@/lib/chapter-script-blocks';
import type { WordChapterLayout } from '@/lib/word/wordTypes';
import type { CastMember } from '@/schemas/playCast';

import { inlineToPdf, plainStyle } from './inlineToPdf';
import { PDF_STYLES } from './pdfStyles';

/** One poem indent step: half an inch, in points. */
const POEM_INDENT_STEP = 36;

/** The gap after a stanza, in points: about one line of 12-point text. */
const STANZA_GAP = 12;

/** The most lines a stanza may have and still be kept on one page (a longer one may break). */
const LONGEST_KEPT_STANZA = 24;

/** A song's part name, in points, as in the Word file. */
const PART_NAME_SIZE = 10;

/** The play's name column, in points: an inch and a half, as in the Word file. */
const PLAY_NAME_COLUMN = 108;

/** The gap after a speech or a direction, in points. */
const PLAY_GAP = 6;

/** A name as the play prints it: bold capitals in the story's language. */
function nameRun(name: string): ContentText {
  return { text: name.toLocaleUpperCase(), bold: true };
}

/**
 * One poem line, as its own line of text.
 *
 * @param line - the line's indent and words
 * @param isCentred - true for a centred poem (no indents)
 * @param isLastInStanza - true for the stanza's last line, which takes the gap after it
 * @returns the line's content
 */
function poemLineContent(line: PoemLine, isCentred: boolean, isLastInStanza: boolean): Content {
  // An empty line keeps its height with a non-breaking space.
  const runs = inlineToPdf(line.content, plainStyle);
  const text = runs.length > 0 ? runs : [{ text: '\u00a0' }];
  const left = isCentred ? 0 : line.indentSteps * POEM_INDENT_STEP;
  return {
    text,
    alignment: isCentred ? 'center' : 'left',
    margin: [left, 0, 0, isLastInStanza ? STANZA_GAP : 0],
  };
}

/**
 * A poem's top-level piece: a stanza as its lines, a poem title as a heading.
 *
 * @param node - the Markdown piece
 * @param isCentred - true for a centred poem
 * @returns its content, or null when the prose rules draw it (pictures, lists, quotes)
 */
function poemBlockToPdf(node: RootContent, isCentred: boolean): Content[] | null {
  if (node.type === 'heading') {
    return [
      {
        text: inlineToPdf(node.children, plainStyle),
        style: PDF_STYLES.heading3,
        alignment: isCentred ? 'center' : 'left',
        headlineLevel: 1,
      },
    ];
  }
  if (node.type !== 'paragraph' || node.children.some((child) => child.type === 'image')) {
    return null;
  }
  // A stanza stays on one page where it fits.
  const lines = poemLinesOf(node);
  const name = songPartOfLine(lines[0]?.content ?? []);
  const poemLines = name === null ? lines : lines.slice(1);
  const drawn = poemLines.map((line, index) =>
    poemLineContent(line, isCentred, index === poemLines.length - 1),
  );
  const stack = name === null ? drawn : [songPartContent(name, isCentred), ...drawn];
  return [{ stack, unbreakable: lines.length <= LONGEST_KEPT_STANZA }];
}

/** A song's part name over its stanza (S1-E3-27), bold and small. */
function songPartContent(name: string, isCentred: boolean): Content {
  return {
    text: name,
    bold: true,
    fontSize: PART_NAME_SIZE,
    alignment: isCentred ? 'center' : 'left',
    margin: [0, 0, 0, 2],
  };
}

/** An act (heading 2) in capitals or a scene (heading 3), centred. */
function playHeadingToPdf(node: Heading): Content {
  const isAct = node.depth <= 2;
  return {
    text: inlineToPdf(node.children, { ...plainStyle, allCaps: isAct }),
    style: isAct ? PDF_STYLES.heading2 : PDF_STYLES.heading3,
    alignment: 'center',
    headlineLevel: 1,
  };
}

/**
 * A name in its column, the line beside it; wrapped lines stay under the line.
 *
 * @param name - a character's name or a sound's word, as it is printed
 * @param line - what follows it
 * @returns the row
 */
function namedLine(name: ContentText, line: PhrasingContent[]): Content {
  return {
    columns: [
      { width: PLAY_NAME_COLUMN, text: [name] },
      { width: '*', text: inlineToPdf(line, plainStyle) },
    ],
    columnGap: 0,
    margin: [0, 0, 0, PLAY_GAP],
  };
}

/**
 * A play's top-level piece: an act or scene heading, a speech or a direction.
 *
 * @param node - the Markdown piece
 * @param previous - the piece before it, to tell a direction that sets the scene
 * @returns its content, or null when the prose rules draw it
 */
function playBlockToPdf(node: RootContent, previous: RootContent | undefined): Content[] | null {
  if (node.type === 'heading') return [playHeadingToPdf(node)];
  if (node.type !== 'paragraph') return null;
  // An audio drama's sound or music (S1-E3-26): its word as it is written, not in capitals.
  const sound = soundLineOf(node);
  if (sound !== null) return [namedLine({ text: sound.word, bold: true }, sound.line)];
  const block = playBlockOf(node);
  if (block === null) return null;
  if (block.kind === 'speech') return [namedLine(nameRun(block.name), block.line)];
  // A direction: italics, indented to the lines, or centred when it opens a scene.
  const text = inlineToPdf(block.words, { ...plainStyle, italics: true });
  if (previous?.type === 'heading') {
    return [{ text, alignment: 'center', margin: [0, 0, 0, PLAY_GAP] }];
  }
  return [{ text, margin: [PLAY_NAME_COLUMN, 0, 0, PLAY_GAP] }];
}

/** Script margins in points from the text's edges, as the Word file has them. */
const SCRIPT_MARGINS: Record<ScriptKind, [number, number]> = {
  scene: [0, 0],
  action: [0, 0],
  character: [158, 0],
  bracket: [115, 137],
  dialogue: [72, 108],
  transition: [0, 0],
};

/** The space over each kind of line: none where a speech follows its speaker. */
const SCRIPT_SPACE_BEFORE: Record<ScriptKind, number> = {
  scene: 24,
  action: 12,
  character: 12,
  bracket: 0,
  dialogue: 0,
  transition: 12,
};

/** One line of a script as its block; names, scenes and transitions print in capitals. */
function scriptLineToPdf({ kind, content }: ScriptPiece): Content {
  const isCapitals = kind === 'scene' || kind === 'character' || kind === 'transition';
  const [left, right] = SCRIPT_MARGINS[kind];
  return {
    text: inlineToPdf(content, { ...plainStyle, allCaps: isCapitals }),
    alignment: kind === 'transition' ? 'right' : 'left',
    margin: [left, SCRIPT_SPACE_BEFORE[kind], right, 0],
  };
}

/**
 * A top-level piece of a play or a poem in the PDF.
 *
 * @param node - the Markdown piece
 * @param layout - the chapter's layout and, for a poem, its alignment
 * @param previous - the piece before it
 * @returns its content, or null when the prose rules draw it (prose chapters always)
 */
export function layoutBlockToPdf(
  node: RootContent,
  layout: WordChapterLayout,
  previous: RootContent | undefined,
): Content[] | null {
  if (layout.layout === 'poem') return poemBlockToPdf(node, layout.poemAlignment === 'centre');
  if (layout.layout === 'play') return playBlockToPdf(node, previous);
  if (layout.layout === 'script') return scriptPiecesOf(node)?.map(scriptLineToPdf) ?? null;
  return null;
}

/**
 * A play's cast under its label, "MARA sings alto, sixteen", as the Word file lists it.
 *
 * @param cast - the characters, in the writer's order
 * @param heading - "Characters", translated
 * @returns the content, or nothing for an empty cast
 */
export function castToPdf(cast: CastMember[], heading: string): Content[] {
  if (cast.length === 0) return [];
  const lines: Content[] = cast.map((member) => ({
    text:
      member.note === ''
        ? [nameRun(member.name)]
        : [nameRun(member.name), { text: ` ${member.note}` }],
    margin: [0, 0, 0, 3],
  }));
  return [
    { text: heading, style: PDF_STYLES.heading2, headlineLevel: 1 },
    ...lines,
    { text: '', margin: [0, 0, 0, 8] },
  ];
}
