/**
 * A play's and a poem's pieces as Word paragraphs, for the shared Word builder (bundle LAYOUTS-5:
 * "Word and PDF exports keep the layouts"; boards B16-ReaderPlay and B17-ReaderPoem show how the
 * reader draws them, and the file follows the same shape).
 *
 * A play:
 * - an act (heading 2) is a centred Heading 2 in capitals, a scene (heading 3) a centred
 *   Heading 3, so both stay real headings in Word's navigation pane;
 * - a speech is the name in bold capitals in a column at the left, then a tab and the line; long
 *   lines wrap under the line, not under the name (a hanging indent);
 * - a stage direction is in italics, indented to the lines; the one straight after an act or
 *   scene heading sets the scene and is centred;
 * - the cast (stories.play_cast) is listed under "Characters" before the first play chapter.
 * A poem:
 * - every line is its own paragraph, so a long line wraps under a hanging indent instead of losing
 *   its shape, and each indent step moves the line a half inch in; a stanza's lines are kept on one
 *   page where they fit, with a blank line's gap after the stanza;
 * - a centred poem centres every line and leaves the indents out (board D15);
 * - a poem title (heading 3) is a Heading 3, centred in a centred poem.
 * A film script (S1-E3-25) is Courier 12 with script margins: names, scenes and transitions in
 * capitals, dialogue and "how it is said" indented, transitions at the right.
 * A song's stanza has its name, small and bold, over its lines (S1-E3-27), and an audio drama's
 * sound or music stands like a speech with its word in the names' column (S1-E3-26).
 * The words keep their bold, italic, links and footnotes through inlineToWord().
 * Who calls it: chapterTextToWord() and storyToWord(). What it calls: chapter-layout-blocks.ts
 * (which reads the pieces from the Markdown), inlineToWord() and the docx library.
 */
import { AlignmentType, HeadingLevel, Paragraph, Tab, TabStopType, TextRun } from 'docx';
import type { Heading, PhrasingContent, RootContent } from 'mdast';

import { songPartOfLine, soundLineOf } from '@/lib/chapter-bracket-names';
import { playBlockOf, poemLinesOf, type PoemLine } from '@/lib/chapter-layout-blocks';
import { scriptPiecesOf, type ScriptKind, type ScriptPiece } from '@/lib/chapter-script-blocks';
import type { CastMember } from '@/schemas/playCast';

import { inlineToWord, plainStyle, textRun } from './inlineToWord';
import type { WordChapterLayout } from './wordTypes';

/** One poem indent step: half an inch, in twentieths of a point (Word's unit). */
const POEM_INDENT_STEP = 720;

/** How far a poem line's wrapped part hangs in from the line's own start: a quarter inch. */
const POEM_HANG = 360;

/** The gap after a stanza: one line of 12-point text. */
const STANZA_GAP = 240;

/** A song's part name: 10 points, in Word's half points. */
const PART_NAME_SIZE = 20;

/** The play's name column: an inch and a half, about the reader's 148 px column. */
const PLAY_NAME_COLUMN = 2160;

/** The gap after a speech or a direction, half a line. */
const PLAY_GAP = 120;

/** True for an act or scene heading, after which a direction sets the scene. */
function isHeading(node: RootContent | undefined): node is Heading {
  return node?.type === 'heading';
}

/**
 * One poem line as its own paragraph.
 *
 * @param line - the line's indent and words
 * @param isCentred - true for a centred poem (no indents)
 * @param isLastInStanza - true for the stanza's last line, which takes the gap after it
 * @returns the paragraph
 */
function poemLineParagraph(line: PoemLine, isCentred: boolean, isLastInStanza: boolean): Paragraph {
  // Step 1: the words; an empty line keeps its height with an empty run.
  const runs = inlineToWord(line.content, plainStyle);
  const children = runs.length > 0 ? runs : [new TextRun('')];
  // Step 2: the gap after the stanza, and its lines kept together on a page.
  const spacing = { before: 0, after: isLastInStanza ? STANZA_GAP : 0 };
  if (isCentred) {
    return new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing,
      keepNext: !isLastInStanza,
      children,
    });
  }
  // Step 3: the indent, with the wrapped part of a long line hanging under the line's start.
  const left = line.indentSteps * POEM_INDENT_STEP + POEM_HANG;
  return new Paragraph({
    indent: { left, hanging: POEM_HANG },
    spacing,
    keepNext: !isLastInStanza,
    keepLines: true,
    children,
  });
}

/**
 * A poem's top-level piece: a stanza as its lines, a poem title as a Heading 3.
 *
 * @param node - the Markdown piece
 * @param isCentred - true for a centred poem
 * @returns its paragraphs, or null when the prose rules draw it (pictures, lists, quotes)
 */
function poemBlockToWord(node: RootContent, isCentred: boolean): Paragraph[] | null {
  if (node.type === 'heading') {
    return [
      new Paragraph({
        heading: HeadingLevel.HEADING_3,
        alignment: isCentred ? AlignmentType.CENTER : undefined,
        children: inlineToWord(node.children, plainStyle),
      }),
    ];
  }
  if (node.type !== 'paragraph' || node.children.some((child) => child.type === 'image')) {
    return null;
  }
  const lines = poemLinesOf(node);
  const name = songPartOfLine(lines[0]?.content ?? []);
  const poemLines = name === null ? lines : lines.slice(1);
  const drawn = poemLines.map((line, index) =>
    poemLineParagraph(line, isCentred, index === poemLines.length - 1),
  );
  return name === null ? drawn : [songPartParagraph(name, isCentred), ...drawn];
}

/** A song's part name over its stanza (S1-E3-27): bold and small, on the page of its first line. */
function songPartParagraph(name: string, isCentred: boolean): Paragraph {
  return new Paragraph({
    alignment: isCentred ? AlignmentType.CENTER : undefined,
    spacing: { before: 0, after: 40 },
    keepNext: true,
    children: [new TextRun({ text: name, bold: true, size: PART_NAME_SIZE })],
  });
}

/** An act (heading 2) in capitals or a scene (heading 3), centred, as real Word headings. */
function playHeadingToWord(node: Heading): Paragraph {
  const isAct = node.depth <= 2;
  return new Paragraph({
    heading: isAct ? HeadingLevel.HEADING_2 : HeadingLevel.HEADING_3,
    alignment: AlignmentType.CENTER,
    children: inlineToWord(node.children, { ...plainStyle, allCaps: isAct }),
  });
}

/**
 * A name in its column, a tab, then the line; wrapped lines hang under the line.
 *
 * @param name - a character's name or a sound's word, as it is printed
 * @param line - what follows it
 * @returns the paragraph
 */
function namedLine(name: TextRun, line: PhrasingContent[]): Paragraph {
  return new Paragraph({
    indent: { left: PLAY_NAME_COLUMN, hanging: PLAY_NAME_COLUMN },
    tabStops: [{ type: TabStopType.LEFT, position: PLAY_NAME_COLUMN }],
    spacing: { after: PLAY_GAP },
    children: [name, new TextRun({ children: [new Tab()] }), ...inlineToWord(line, plainStyle)],
  });
}

/**
 * A play's top-level piece: an act or scene heading, a speech or a direction.
 *
 * @param node - the Markdown piece
 * @param previous - the piece before it, to tell a direction that sets the scene
 * @returns its paragraphs, or null when the prose rules draw it
 */
function playBlockToWord(node: RootContent, previous: RootContent | undefined): Paragraph[] | null {
  if (node.type === 'heading') return [playHeadingToWord(node)];
  if (node.type !== 'paragraph') return null;
  // An audio drama's sound or music (S1-E3-26): its word as it is written, not in capitals.
  const sound = soundLineOf(node);
  if (sound !== null) {
    return [namedLine(new TextRun({ text: sound.word, bold: true }), sound.line)];
  }
  const block = playBlockOf(node);
  if (block === null) return null;
  const spacing = { after: PLAY_GAP };
  if (block.kind === 'speech') {
    const name = new TextRun({ text: block.name, bold: true, allCaps: true });
    return [namedLine(name, block.line)];
  }
  // A direction: italics, indented to the lines, or centred when it opens a scene.
  const words = inlineToWord(block.words, { ...plainStyle, italics: true });
  if (isHeading(previous)) {
    return [new Paragraph({ alignment: AlignmentType.CENTER, spacing, children: words })];
  }
  return [new Paragraph({ indent: { left: PLAY_NAME_COLUMN }, spacing, children: words })];
}

/** A script's Courier 12 (half-points). */
const SCRIPT_FONT = { font: 'Courier New', size: 24 };

/** Script margins in twentieths of a point from the text's edges (a screenplay's usual places). */
const SCRIPT_INDENTS: Record<ScriptKind, { left: number; right: number }> = {
  scene: { left: 0, right: 0 },
  action: { left: 0, right: 0 },
  character: { left: 3168, right: 0 },
  bracket: { left: 2304, right: 2736 },
  dialogue: { left: 1440, right: 2160 },
  transition: { left: 0, right: 0 },
};

/** The space over each kind of line: none where a speech follows its speaker. */
const SCRIPT_SPACE_BEFORE: Record<ScriptKind, number> = {
  scene: 480,
  action: 240,
  character: 240,
  bracket: 0,
  dialogue: 0,
  transition: 240,
};

/** One line of a script as its paragraph; names, scenes and transitions print in capitals. */
function scriptLineParagraph({ kind, content }: ScriptPiece): Paragraph {
  const isCapitals = kind === 'scene' || kind === 'character' || kind === 'transition';
  const runs = inlineToWord(content, { ...plainStyle, ...SCRIPT_FONT, allCaps: isCapitals });
  return new Paragraph({
    indent: SCRIPT_INDENTS[kind],
    alignment: kind === 'transition' ? AlignmentType.RIGHT : undefined,
    spacing: { before: SCRIPT_SPACE_BEFORE[kind], after: 0 },
    keepNext: kind === 'character' || kind === 'bracket' || kind === 'scene',
    children: runs,
  });
}

/**
 * A top-level piece of a play or a poem in Word.
 *
 * @param node - the Markdown piece
 * @param layout - the chapter's layout and, for a poem, its alignment
 * @param previous - the piece before it
 * @returns its paragraphs, or null when the prose rules draw it (prose chapters always)
 */
export function layoutBlockToWord(
  node: RootContent,
  layout: WordChapterLayout,
  previous: RootContent | undefined,
): Paragraph[] | null {
  if (layout.layout === 'poem') return poemBlockToWord(node, layout.poemAlignment === 'centre');
  if (layout.layout === 'play') return playBlockToWord(node, previous);
  if (layout.layout === 'script') return scriptPiecesOf(node)?.map(scriptLineParagraph) ?? null;
  return null;
}

/**
 * A play's cast under its label, "MARA sings alto, sixteen", as the reader's Characters box lists
 * it (LAYOUTS-3, board B16).
 *
 * @param cast - the characters, in the writer's order
 * @param heading - "Characters", translated
 * @returns the paragraphs, or nothing for an empty cast
 */
export function castToWord(cast: CastMember[], heading: string): Paragraph[] {
  if (cast.length === 0) return [];
  const lines = cast.map(
    (member) =>
      new Paragraph({
        spacing: { after: 60 },
        children: [
          new TextRun({ text: member.name, bold: true, allCaps: true }),
          ...(member.note === '' ? [] : [textRun(` ${member.note}`, plainStyle)]),
        ],
      }),
  );
  return [
    new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(heading)] }),
    ...lines,
  ];
}
