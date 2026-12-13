/**
 * sketchEditor: the formatting behind the home page's try-it editor (Robert, 12 Dec 2026: "the
 * mini writer did not copy all the features that we have in the design canvas"; board A02's
 * toolbar for prose: Bold, Italic, Heading, Quote, List, Scene break, Link and Undo; a poem and a
 * play get their own bars, sketchToolsByLayout, Robert, 13 Dec 2026; Picture left out until
 * members can add pictures, Robert, 13 Dec 2026).
 *
 * The try-it editor runs the same TipTap formatting as the chapter editor (editorExtensions.ts:
 * headings 2 and 3, bold, italic, quote, bullet list, scene break and safe links; no code,
 * strike-through or underline, because the stored Markdown subset has no place for them, rule 8),
 * without pictures, cards or footnotes, which need an account. What it holds turns into chapter
 * Markdown with the chapter editor's own converter, so the draft kept at sign-up (KEEPIT-1)
 * opens in Write with the same formatting.
 * Who uses it: LandingSketchEditor (the extensions) and LandingWriteSketch (the tools and the
 * Markdown). What it calls: StarterKit, editorDocumentToMarkdown, playSpeechLine.
 */
import type { Editor, JSONContent } from '@tiptap/core';
import StarterKit from '@tiptap/starter-kit';

import { editorDocumentToMarkdown, type EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { isAllowedLink } from '@/lib/safe-links';
import { playSpeechLine, type SketchLayout } from '@/lib/keptSketch';

import {
  breakSketchStanza,
  PoemSwitch,
  sketchPoemLines,
  togglePlayDirection,
} from './sketchLayoutCommands';

/** Every tool the bar can show; each layout shows its own set (sketchToolsByLayout). */
export const sketchTools = [
  'bold',
  'italic',
  'heading',
  'quote',
  'list',
  'sceneBreak',
  'poemTitle',
  'stanzaBreak',
  'centre',
  'act',
  'scene',
  'character',
  'direction',
  'link',
  'undo',
] as const;
export type SketchTool = (typeof sketchTools)[number];

/**
 * The bar for each layout, as the chapter editor's bar changes with it (Robert, 13 Dec 2026):
 * prose keeps board A02's tools; a poem has Poem title, Stanza break and Centre (board D15); a
 * play has Act, Scene, Character and Direction (board D14), drawn as words like the chapter
 * editor's play buttons.
 */
export const sketchToolsByLayout: Record<SketchLayout, readonly SketchTool[]> = {
  prose: ['bold', 'italic', 'heading', 'quote', 'list', 'sceneBreak', 'link', 'undo'],
  poem: ['bold', 'italic', 'poemTitle', 'stanzaBreak', 'centre', 'link', 'undo'],
  play: ['bold', 'italic', 'act', 'scene', 'character', 'direction', 'undo'],
};

/** The play's tools, which show as words rather than icons. */
export const wordSketchTools: readonly SketchTool[] = ['act', 'scene', 'character', 'direction'];

/** The tools a phone keeps in the bar; the rest wait behind More (board A02 at 390 px). */
export const phoneSketchTools: readonly SketchTool[] = [
  'bold',
  'italic',
  'heading',
  'poemTitle',
  'stanzaBreak',
  'character',
  'undo',
];

/** The tools that show as pressed while the caret sits in their formatting. */
export const pressableSketchTools: readonly SketchTool[] = [
  'bold',
  'italic',
  'heading',
  'quote',
  'list',
  'poemTitle',
  'centre',
  'act',
  'scene',
  'link',
];

/**
 * The editor's extensions: the chapter editor's formatting, nothing that needs an account.
 *
 * @param poemSwitch - turns the poem's Enter key on while the layout is Poem
 * @returns the extension list
 */
export function sketchExtensions(poemSwitch: PoemSwitch = new PoemSwitch(false)) {
  return [
    // A poem's Enter: a new line, and Enter twice a new stanza (sketchLayoutCommands.ts).
    sketchPoemLines(poemSwitch),
    StarterKit.configure({
      heading: { levels: [2, 3] },
      code: false,
      codeBlock: false,
      strike: false,
      underline: false,
      link: {
        openOnClick: false,
        autolink: true,
        defaultProtocol: 'https',
        protocols: ['http', 'https', 'mailto'],
        // The same rule as the chapter editor and the server: never javascript: or data:.
        isAllowedUri: (url) => isAllowedLink(url),
        HTMLAttributes: { rel: 'nofollow ugc noopener', target: '_blank' },
      },
    }),
  ];
}

/**
 * The commands behind the tools that change the text. Link opens a row, Centre changes the
 * poem's look and Character needs the word for "Name", so the screen runs those three.
 */
const toolCommands: Partial<Record<SketchTool, (editor: Editor) => void>> = {
  bold: (editor) => editor.chain().focus().toggleBold().run(),
  italic: (editor) => editor.chain().focus().toggleItalic().run(),
  heading: (editor) => editor.chain().focus().toggleHeading({ level: 2 }).run(),
  quote: (editor) => editor.chain().focus().toggleBlockquote().run(),
  list: (editor) => editor.chain().focus().toggleBulletList().run(),
  sceneBreak: (editor) => editor.chain().focus().setHorizontalRule().run(),
  poemTitle: (editor) => editor.chain().focus().toggleHeading({ level: 3 }).run(),
  stanzaBreak: (editor) => breakSketchStanza(editor),
  act: (editor) => editor.chain().focus().toggleHeading({ level: 2 }).run(),
  scene: (editor) => editor.chain().focus().toggleHeading({ level: 3 }).run(),
  direction: (editor) => togglePlayDirection(editor),
  undo: (editor) => editor.chain().focus().undo().run(),
};

/**
 * Runs one tool on the editor.
 *
 * @param editor - the try-it editor
 * @param tool - the tool pressed
 * @returns true when the tool changed the text, false for Link, Centre and Character (the
 *   screen runs them)
 */
export function runSketchTool(editor: Editor, tool: SketchTool): boolean {
  const command = toolCommands[tool];
  if (command === undefined) return false;
  command(editor);
  return true;
}

/** The TipTap name each pressable tool reads. */
const activeNames: Partial<Record<SketchTool, [string, Record<string, unknown>?]>> = {
  bold: ['bold'],
  italic: ['italic'],
  heading: ['heading', { level: 2 }],
  quote: ['blockquote'],
  list: ['bulletList'],
  poemTitle: ['heading', { level: 3 }],
  act: ['heading', { level: 2 }],
  scene: ['heading', { level: 3 }],
  link: ['link'],
};

/**
 * The tools pressed where the caret is now.
 *
 * @param editor - the try-it editor
 * @returns the pressed tools
 */
export function activeSketchTools(editor: Editor): SketchTool[] {
  return pressableSketchTools.filter((tool) => {
    const active = activeNames[tool];
    return active !== undefined && editor.isActive(active[0], active[1]);
  });
}

/**
 * Sets or replaces the link on the selected words.
 *
 * @param editor - the try-it editor
 * @param address - what the visitor typed
 * @returns false when the address is not one the platform allows (http, https, mailto)
 */
export function setSketchLink(editor: Editor, address: string): boolean {
  const trimmed = address.trim();
  const href = /^[a-z]+:/i.test(trimmed) ? trimmed : `https://${trimmed}`;
  if (trimmed === '' || !isAllowedLink(href)) return false;
  editor.chain().focus().extendMarkRange('link').setLink({ href }).run();
  return true;
}

/**
 * The plain words of a paragraph that holds one unformatted run of text, or null.
 *
 * @param node - one top-level block of the document
 * @returns the words, or null for anything else
 */
function plainParagraphText(node: JSONContent): string | null {
  if (node.type !== 'paragraph' || node.content?.length !== 1) return null;
  const only = node.content[0];
  if (only?.type !== 'text' || (only.marks ?? []).length > 0) return null;
  return only.text ?? '';
}

/**
 * Reads "MARA: words" as a speech: a name of at most four words, a colon, then the line.
 *
 * @param text - the paragraph's words
 * @returns the name and the line, or null
 */
function readSpeech(text: string): { name: string; words: string } | null {
  const speech = playSpeechLine.exec(text);
  const name = speech?.[1]?.trim() ?? '';
  const words = speech?.[2] ?? '';
  if (name === '' || words === '' || name.split(/\s+/).length > 4) return null;
  return { name, words };
}

/**
 * In a play, a plain paragraph typed as "MARA: words" becomes a speech, "**MARA:** words", as
 * plain typing did before (keptSketch.ts), so the chapter opens in the play editor with the name
 * beside its line.
 *
 * @param node - one top-level block of the document
 * @returns the block, with the speech marked when it is one
 */
function asPlaySpeech(node: JSONContent): JSONContent {
  const text = plainParagraphText(node);
  const speech = text === null ? null : readSpeech(text);
  if (speech === null) return node;
  return {
    type: 'paragraph',
    content: [
      { type: 'text', text: `${speech.name}:`, marks: [{ type: 'bold' }] },
      { type: 'text', text: ` ${speech.words}` },
    ],
  };
}

/**
 * The editor's text as chapter Markdown (the Markdown subset of rule 8).
 *
 * @param document - the editor's document (editor.getJSON())
 * @param layout - the layout picked in the bar
 * @returns the chapter Markdown
 */
export function sketchMarkdown(document: JSONContent, layout: SketchLayout): string {
  const blocks = document.content ?? [];
  const shaped = layout === 'play' ? blocks.map(asPlaySpeech) : blocks;
  return editorDocumentToMarkdown({ ...document, content: shaped } as EditorNode).trim();
}
