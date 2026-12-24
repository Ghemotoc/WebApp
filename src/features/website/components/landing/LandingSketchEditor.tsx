/**
 * LandingSketchEditor: the story field of the home page's try-it editor, a small TipTap editor
 * with the chapter editor's formatting (Robert, 12 Dec 2026: the try-it editor gets every tool
 * on the canvas, board A02). It is loaded only when the Write band is about to scroll into view
 * (SPEED-2), so a visitor who reads the top of the home page never downloads the text editor.
 *
 * It tells the screen around it what it needs: the editor's controls once (for the toolbar and Join
 * free), and on every change the word count, the pressed tools and whether it is empty (for the prompt).
 * Who uses it: LandingWriteSketch (lazy). What it calls: TipTap, sketchExtensions,
 * activeSketchTools, sketchControls, cleanPastedHtml and countSketchWords.
 */
import type { Editor } from '@tiptap/core';
import { EditorContent, useEditor } from '@tiptap/react';
import { useEffect, useState, type CSSProperties } from 'react';

import { cleanPastedHtml } from '@/features/writing/lib/pasteCleaning';

import {
  activeSketchTools,
  sketchControls,
  sketchExtensions,
  type SketchControls,
} from '../../lib/sketchEditor';
import { PoemSwitch } from '../../lib/sketchLayoutCommands';
import type { SketchTool } from '../../lib/sketchTools';
import { countSketchWords } from '../../lib/sketchWords';

/**
 * The chapter text's layout class for each pick, so the field looks like the real editor's poem
 * (stanza lines) or play (closer blocks) and not only its data-layout (Robert, 13 Dec 2026: "the
 * editor should change too").
 */
const layoutClassNames: Record<string, string> = {
  prose: '',
  poem: 'tmc-poem',
  play: 'tmc-play',
};

/** What the editor reports after each change. */
export interface SketchSnapshot {
  words: number;
  pressed: SketchTool[];
  isEmpty: boolean;
}

/** What the editor needs from the screen. */
export interface LandingSketchEditorProps {
  /** The field's name for screen readers ("Story text"). */
  label: string;
  /** The prompt shown while the field is empty, which follows the layout. */
  placeholder: string;
  /** The layout, as data-layout and the chapter text's layout class. */
  layout: string;
  /** A poem set in the centre (the poem's Centre tool). */
  isCentred: boolean;
  /** The text size picked with Aa, or undefined for the reading size. */
  sizeStyle: CSSProperties | undefined;
  /** Hands the screen what the bar and Join free need, once the editor exists. */
  onReady: (controls: SketchControls) => void;
  onChange: (snapshot: SketchSnapshot) => void;
}

/**
 * What the screen needs to know now.
 *
 * @param editor - the editor
 * @returns the snapshot
 */
function snapshotOf(editor: Editor): SketchSnapshot {
  return {
    words: countSketchWords(editor.getText({ blockSeparator: ' ' })),
    pressed: activeSketchTools(editor),
    isEmpty: editor.isEmpty,
  };
}

/**
 * Renders the story field.
 *
 * @param props - see LandingSketchEditorProps
 * @returns the field
 */
export function LandingSketchEditor(props: LandingSketchEditorProps) {
  const { label, placeholder, layout, isCentred, sizeStyle, onReady, onChange } = props;
  // The poem's Enter key asks this switch on each press, so a change of layout needs no new
  // editor; the effect below keeps it in step with the layout.
  const [poemSwitch] = useState(() => new PoemSwitch(layout === 'poem'));
  const editor = useEditor({
    extensions: sketchExtensions(poemSwitch),
    content: '',
    editorProps: {
      attributes: {
        id: 'landing-sketch-text',
        'aria-label': label,
        'aria-multiline': 'true',
        role: 'textbox',
        // "!" wins over the chapter editor's own 20rem, so the field doesn't grow when it loads.
        class: 'min-h-[140px]! outline-none',
      },
      // Text pasted from Word, Google Docs or a web page keeps only the allowed formatting.
      transformPastedHTML: (html) => cleanPastedHtml(html),
    },
    // Every keystroke and every caret move updates the word count and the pressed tools.
    onTransaction: ({ editor: changed }) => onChange(snapshotOf(changed)),
  });
  // Keep the poem's Enter key on only while the layout is Poem.
  useEffect(() => {
    poemSwitch.set(layout === 'poem');
  }, [poemSwitch, layout]);
  // Step 1: hand the editor's controls to the toolbar once it exists.
  useEffect(() => {
    if (editor !== null) onReady(sketchControls(editor));
  }, [editor, onReady]);
  // Step 2: the field, with its prompt drawn behind it while it is empty, in the layout's look.
  const isEmpty = editor?.isEmpty ?? true;
  return (
    // data-story-text marks a story's own type and paragraph gap, as in the reader's ChapterText.
    <div
      data-story-text=""
      className={`tmc-chapter-text tmc-chapter-text--editor relative ${layoutClassNames[layout] ?? ''} ${
        layout === 'poem' && isCentred ? 'tmc-poem--centre' : ''
      }`}
      data-layout={layout}
      style={sizeStyle}
    >
      {isEmpty ? (
        <p
          aria-hidden="true"
          className="pointer-events-none absolute inset-x-0 top-0 m-0 text-ink-muted"
        >
          {placeholder}
        </p>
      ) : null}
      <EditorContent editor={editor} />
    </div>
  );
}
