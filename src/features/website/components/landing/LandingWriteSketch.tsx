/**
 * LandingWriteSketch: the editor made small, in the Write band of "Everything a story needs"
 * (NEWLOOK-3b; board A02's mini editor, from the latest canvas kit, 01a-home.js miniEditor()).
 *
 * Every part works, so a visitor can try the editor before joining (BUGS, Robert, 12 Dec 2026,
 * and his note the same morning: "the mini writer did not copy all the features that we have in
 * the design canvas"):
 * - Prose, Poem and Play are a real radio group; the pick changes the story field's prompt.
 * - Bold, Italic, Heading, Quote, List, Scene break, Link and Undo format the text as the chapter
 *   editor does (sketchEditor.ts). Picture says pictures need an account and links to Join free,
 *   because every picture goes through the picture check (CLAUDE.md rule 19). Under 600 px the
 *   bar keeps Bold, Italic, Heading and Undo and More shows the rest (LandingSketchToolbar).
 * - Aa steps the story field's text size through Medium, Large and Small.
 * - The title and the story take typing and the word count follows it.
 * The story field is a small TipTap editor loaded on its own (LandingSketchEditor), so the home
 * page's first load stays the same; until it arrives a grey field with the prompt holds its place.
 * Nothing is sent anywhere while the visitor types. Join free keeps the title, the formatted text
 * (as chapter Markdown) and the layout in this browser, the sign-up sends them, and the new
 * account finds them in Write as a draft with the same formatting (KEEPIT-1).
 * Who uses it: LandingStoryParts. What it calls: LandingSketchToolbar, LandingSketchEditor,
 * LandingSketchRows, sketchEditor and keepFormattedSketch.
 */
import type { Editor } from '@tiptap/core';
import { lazy, Suspense, useCallback, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { keepFormattedSketch, SKETCH_TITLE_LIMIT } from '@/lib/keptSketch';

import {
  sketchPlaceholderKeys,
  sketchSizeStyles,
  type SketchKind,
  type SketchSize,
} from '../../lib/sketchChoices';
import {
  runSketchTool,
  setSketchLink,
  sketchMarkdown,
  type SketchTool,
} from '../../lib/sketchEditor';

import type { SketchSnapshot } from './LandingSketchEditor';
import { SketchLinkRow, SketchPictureRow } from './LandingSketchRows';
import { LandingSketchToolbar } from './LandingSketchToolbar';

/** The story field, loaded on its own so TipTap stays out of the home page's first load. */
const LandingSketchEditor = lazy(() =>
  import('./LandingSketchEditor').then((module) => ({ default: module.LandingSketchEditor })),
);

/** The row open under the bar, if any. */
type OpenRow = 'none' | 'link' | 'picture';

/** The snapshot before the editor has loaded. */
const emptySnapshot: SketchSnapshot = { words: 0, pressed: [], isEmpty: true };

/**
 * The field that holds the story field's place while it loads: the same height and prompt.
 *
 * @param props.prompt - the layout's prompt
 * @returns the placeholder
 */
function LoadingField({ prompt }: { prompt: string }) {
  return <p className="m-0 min-h-[204px] font-story type-reading text-ink-muted">{prompt}</p>;
}

/**
 * The editor's state and what the bar's presses do.
 *
 * @returns the state and the handlers
 */
function useSketchState() {
  const editorRef = useRef<Editor | null>(null);
  const [isReady, setIsReady] = useState(false);
  const [snapshot, setSnapshot] = useState<SketchSnapshot>(emptySnapshot);
  const [openRow, setOpenRow] = useState<OpenRow>('none');
  const onReady = useCallback((editor: Editor) => {
    editorRef.current = editor;
    setIsReady(true);
  }, []);
  /** Runs a tool, or opens its row for Link and Picture. */
  function onTool(tool: SketchTool) {
    const editor = editorRef.current;
    if (editor === null) return;
    if (tool === 'link' || tool === 'picture') {
      setOpenRow((open) => (open === tool ? 'none' : tool));
      return;
    }
    runSketchTool(editor, tool);
  }
  /** Sets the link on the selected words; false when the address isn't allowed. */
  function onAddLink(address: string): boolean {
    return editorRef.current !== null && setSketchLink(editorRef.current, address);
  }
  return {
    editorRef,
    isReady,
    snapshot,
    setSnapshot,
    openRow,
    setOpenRow,
    onReady,
    onTool,
    onAddLink,
  };
}

/**
 * The editor's foot: the word count and Join free.
 *
 * @param props.words - the word count
 * @param props.button - the join link's words, from the CMS
 * @param props.onJoin - keeps the sketch on the way to the sign-up
 * @returns the foot
 */
function SketchFooter({
  words,
  button,
  onJoin,
}: {
  words: number;
  button: string;
  onJoin: () => void;
}) {
  const { t } = useTranslation();
  return (
    <div className="flex flex-wrap items-center gap-3 border-t border-hairline bg-paper px-4 py-3 lg:pl-8">
      <p className="m-0 flex-1 type-meta text-ink-muted" aria-live="polite">
        {t('website.landing.sketch.words', { count: words })}
      </p>
      <Link to="/sign-up" onClick={onJoin} className={buttonClassName()}>
        {button}
      </Link>
    </div>
  );
}

/**
 * Renders the small editor.
 *
 * @param props.button - the join link's words, from the CMS
 * @returns the editor
 */
export function LandingWriteSketch({ button }: { button: string }) {
  const { t } = useTranslation();
  const [title, setTitle] = useState('');
  const [kind, setKind] = useState<SketchKind>('prose');
  const [size, setSize] = useState<SketchSize>('medium');
  const [isMoreOpen, setIsMoreOpen] = useState(false);
  const sketch = useSketchState();
  const prompt = t(sketchPlaceholderKeys[kind]);
  /** Keeps the sketch on the way to the sign-up; a visitor who never joins leaves nothing. */
  function keepIt() {
    const editor = sketch.editorRef.current;
    const body = editor === null ? '' : sketchMarkdown(editor.getJSON(), kind);
    keepFormattedSketch({ title, body, layout: kind });
  }
  return (
    <div className="flex min-w-0 flex-col overflow-hidden rounded-card border border-hairline bg-story-paper text-ink shadow-popover">
      <LandingSketchToolbar
        kind={kind}
        onKindChange={setKind}
        size={size}
        onSizeChange={setSize}
        pressed={sketch.snapshot.pressed}
        isReady={sketch.isReady}
        onTool={sketch.onTool}
        isMoreOpen={isMoreOpen}
        onMoreToggle={() => setIsMoreOpen((open) => !open)}
      />
      {sketch.openRow === 'link' ? (
        <SketchLinkRow onAdd={sketch.onAddLink} onClose={() => sketch.setOpenRow('none')} />
      ) : null}
      {sketch.openRow === 'picture' ? <SketchPictureRow onJoin={keepIt} /> : null}
      <div className="flex flex-col gap-3 px-6 py-6 lg:px-8">
        <label htmlFor="landing-sketch-title" className="sr-only">
          {t('website.landing.sketch.titleLabel')}
        </label>
        <input
          id="landing-sketch-title"
          value={title}
          maxLength={SKETCH_TITLE_LIMIT}
          onChange={(event) => setTitle(event.target.value)}
          placeholder={t('website.landing.sketch.titlePlaceholder')}
          className="w-full border-0 bg-transparent p-0 font-story type-h2 text-ink-heading placeholder:text-ink-muted"
        />
        <Suspense fallback={<LoadingField prompt={prompt} />}>
          <LandingSketchEditor
            label={t('website.landing.sketch.textLabel')}
            placeholder={prompt}
            layout={kind}
            sizeStyle={sketchSizeStyles[size]}
            onReady={sketch.onReady}
            onChange={sketch.setSnapshot}
          />
        </Suspense>
      </div>
      <SketchFooter words={sketch.snapshot.words} button={button} onJoin={keepIt} />
    </div>
  );
}
