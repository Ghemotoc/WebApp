/**
 * FootnoteNotePanel: the box where the writer types a footnote's note (BOOKS-D05b; board
 * D13-EditorFootnotes, approved "as drawn").
 *
 * Board values (new look D13, NEWLOOK-7b): a white box (the page colour, the line edge, 16 px
 * corners, the popover shadow) up to 560 px wide, starting at the paragraph's left edge just under
 * the line with its number, from 1024 px; below 1024 px it sits just above the floating formatting
 * bar, full width less 8 px a side (the older board's "the note opens above the bar"), so the
 * on-screen keyboard never hides it. Inside: "Note 1", the note in a field in the story font (its
 * label "Footnote 1 text" for screen readers only), the count "88 of 600 characters", then the
 * quiet Done and the text button Remove (docs/board-fixes.md, D13: the buttons sit on the left).
 * Behaviour: it opens with the focus in the field; Escape, Done or a click outside closes it
 * (a note left empty is taken out, useFootnoteEditing); each change is saved into the text at once.
 * It is a non-modal dialog: the writer can click back into the chapter at any time.
 * Who uses it: EditorPaper. What it calls: useFootnoteEditing's actions, useKeyboardInset and
 * Button.
 */
import type { Editor } from '@tiptap/react';
import { useEffect, useId, useLayoutEffect, useRef, useState, type RefObject } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { MAXIMUM_FOOTNOTE_LENGTH } from '@/lib/chapter-footnotes';
import { normaliseTypedText } from '@/lib/romanian-text';
import { useWritingLanguage } from '@/lib/writing-language';

import type { FootnoteEditing, OpenFootnote } from '../hooks/useFootnoteEditing';
import { useIsWideEditor } from '../hooks/useIsWideEditor';
import { useKeyboardInset } from '../hooks/useKeyboardInset';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The box's widest (board D13's .fnbox max-width). */
const PANEL_WIDTH = 560;

/** The box's place in the text area from 1024 px. */
interface BoxPlace {
  top: number;
  left: number;
  width: number;
}

/** What the panel needs. */
export interface FootnoteNotePanelProps {
  editor: Editor;
  footnotes: FootnoteEditing;
  /** The paper's text area, which the box is placed in from 1024 px. */
  containerRef: RefObject<HTMLDivElement | null>;
}

/**
 * Where the box sits from 1024 px: 8 px under the line with its number, its left edge at the
 * paragraph's, at most 560 px wide and kept inside the text area.
 *
 * @returns the box's top, left and width in the text area, or null below 1024 px
 */
function useBoxPlace(
  editor: Editor,
  openNote: OpenFootnote,
  containerRef: RefObject<HTMLDivElement | null>,
): BoxPlace | null {
  const isWide = useIsWideEditor();
  const [place, setPlace] = useState<BoxPlace | null>(null);
  useLayoutEffect(() => {
    /** Step 1: measure the number and the text area; step 2: keep the box inside the area. */
    function measure() {
      const marker = editor.view.nodeDOM(openNote.position);
      const container = containerRef.current;
      if (!(marker instanceof HTMLElement) || container === null) return;
      const markerBox = marker.getBoundingClientRect();
      const containerBox = container.getBoundingClientRect();
      // The paragraph (or other block) the number sits in gives the box its left edge.
      const block = marker.closest('.ProseMirror > *') ?? marker;
      const left = Math.max(0, block.getBoundingClientRect().left - containerBox.left);
      const width = Math.min(PANEL_WIDTH, containerBox.width - left);
      setPlace({ top: markerBox.bottom - containerBox.top + 8, left, width });
    }
    measure();
    window.addEventListener('resize', measure);
    return () => window.removeEventListener('resize', measure);
  }, [editor, openNote.position, openNote.note, containerRef]);
  return isWide ? place : null;
}

/**
 * Closes the box on Escape and on a press anywhere outside it.
 *
 * @param panelRef - the box
 * @param onClose - closes it
 */
function useClosesOutside(panelRef: RefObject<HTMLDivElement | null>, onClose: () => void) {
  // The latest close, kept in a ref so the listener stays the same one while the box is open.
  const closeRef = useRef(onClose);
  useEffect(() => {
    closeRef.current = onClose;
  });
  useEffect(() => {
    /** A press outside the box closes it; one inside (the field, the buttons) doesn't. */
    function handlePointer(event: PointerEvent) {
      if (event.target instanceof Node && panelRef.current?.contains(event.target)) return;
      closeRef.current();
    }
    /** Escape closes it, wherever the focus is inside the editor. */
    function handleKey(event: KeyboardEvent) {
      if (event.key === 'Escape') closeRef.current();
    }
    document.addEventListener('pointerdown', handlePointer);
    document.addEventListener('keydown', handleKey);
    return () => {
      document.removeEventListener('pointerdown', handlePointer);
      document.removeEventListener('keydown', handleKey);
    };
  }, [panelRef]);
}

/** The box's name: "Note 1" (board D13), a <p> because the box sits inside the chapter text. */
function PanelHeading(props: { id: string; number: number }) {
  const { t } = useEditorTranslation();
  return (
    // A <p>, not a heading: the chapter's headings are the writer's own (the dialog is named by
    // it through aria-labelledby).
    <p id={props.id} className="m-0 type-label font-semibold text-ink-heading">
      {t('footnote.title', { number: props.number })}
    </p>
  );
}

/** The note's field and its count. */
function NoteField(props: { number: number; note: string; onChange: (note: string) => void }) {
  // What is typed here is in the story's language (S1-E3-29).
  const writingLanguage = useWritingLanguage();
  const { t } = useEditorTranslation();
  const fieldId = useId();
  const fieldRef = useRef<HTMLTextAreaElement>(null);
  // The field takes the focus as the box opens, and again when another note opens in it.
  useEffect(() => fieldRef.current?.focus(), [props.number]);
  return (
    <div className="flex flex-col gap-2">
      <label htmlFor={fieldId} className="sr-only">
        {t('footnote.textLabel', { number: props.number })}
      </label>
      <textarea
        ref={fieldRef}
        id={fieldId}
        {...writingLanguage}
        value={props.note}
        maxLength={MAXIMUM_FOOTNOTE_LENGTH}
        aria-describedby={`${fieldId}-count`}
        onChange={(event) => {
          normaliseTypedText(event.target);
          props.onChange(event.target.value);
        }}
        className="field-box min-h-24 w-full resize-y px-4 py-3 font-story type-body"
      />
      <p id={`${fieldId}-count`} className="m-0 type-meta text-ink-muted">
        {t('footnote.count', { count: props.note.length, max: MAXIMUM_FOOTNOTE_LENGTH })}
      </p>
    </div>
  );
}

/**
 * Renders the box for the open note, or nothing while no note is open.
 *
 * @returns the note box
 */
export function FootnoteNotePanel({ editor, footnotes, containerRef }: FootnoteNotePanelProps) {
  if (footnotes.openNote === null) return null;
  return (
    <OpenNoteBox
      editor={editor}
      footnotes={footnotes}
      openNote={footnotes.openNote}
      containerRef={containerRef}
    />
  );
}

/** The box itself, for one open note. */
function OpenNoteBox(props: FootnoteNotePanelProps & { openNote: OpenFootnote }) {
  const { t } = useEditorTranslation();
  const { footnotes, openNote } = props;
  const headingId = useId();
  const panelRef = useRef<HTMLDivElement>(null);
  const place = useBoxPlace(props.editor, openNote, props.containerRef);
  const keyboardInset = useKeyboardInset();
  useClosesOutside(panelRef, footnotes.close);
  // From 1024 px under its number; below that just above the floating formatting bar (72 px).
  const placeStyle =
    place === null
      ? { bottom: `calc(72px + ${keyboardInset}px + env(safe-area-inset-bottom))` }
      : { top: place.top, left: place.left, width: place.width };
  return (
    <div
      ref={panelRef}
      role="dialog"
      aria-labelledby={headingId}
      style={placeStyle}
      className={`z-40 flex flex-col gap-2 rounded-card border border-border bg-editor-paper p-4 shadow-popover ${
        place === null ? 'fixed inset-x-2' : 'absolute'
      }`}
    >
      <PanelHeading id={headingId} number={openNote.number} />
      <NoteField number={openNote.number} note={openNote.note} onChange={footnotes.changeNote} />
      <ButtonRow>
        <Button variant="secondary" size="small" onClick={footnotes.close}>
          {t('footnote.done')}
        </Button>
        <Button variant="text" onClick={footnotes.remove}>
          {t('footnote.remove')}
        </Button>
      </ButtonRow>
    </div>
  );
}
