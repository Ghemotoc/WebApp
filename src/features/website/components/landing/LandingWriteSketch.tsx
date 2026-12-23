/**
 * LandingWriteSketch: the editor made small, in the Write band of "Everything a story needs"
 * (NEWLOOK-3b; board A02's mini editor, from the latest canvas kit, 01a-home.js miniEditor()).
 *
 * Every part works, so a visitor can try the editor before joining (BUGS, Robert, 12 Dec 2026,
 * and his note the same morning: "the mini writer did not copy all the features that we have in
 * the design canvas"):
 * - Prose, Poem, Play, Recipe and How-to are a real radio group; the pick changes the title's and
 *   the story field's prompts and the story field's look (a poem's stanza lines, a play's
 *   spacing). Recipe and How-to show their own boxes instead (LandingSketchFields, S1-E11-85).
 * - Bold, Italic, Heading, Quote, List, Scene break, Link and Undo format the text as the chapter
 *   editor does (sketchEditor.ts). There is no Picture button until members can add pictures
 *   (Robert, 13 Dec 2026). Under 600 px the
 *   bar keeps Bold, Italic, Heading and Undo and More shows the rest (LandingSketchToolbar).
 * - Aa steps the story field's text size through Medium, Large and Small.
 * - The title and the story take typing and the word count follows it.
 * The story field is a small TipTap editor loaded on its own (LandingSketchEditor) once the band
 * nears the screen (SPEED-2); until it arrives a field with the prompt holds its place.
 * Nothing is sent anywhere while the visitor types. Join free keeps the title, the formatted text
 * (as chapter Markdown) and the layout in this browser, the sign-up sends them, and the new
 * account finds them in Write as a draft with the same formatting (KEEPIT-1).
 * Since S1-E11-85 the whole editor is one paper color, with no edges and no shadow.
 * On the Write page (S1-E11-93) it fills the hero band: isWide keeps the text to a readable width
 * in the middle and makes Join free the quiet button.
 * Who uses it: LandingStoryParts, TryEditorBlock and TryEditorTool. What it calls: LandingSketchToolbar, LandingSketchEditor,
 * LandingSketchRows, sketchEditor and keepFormattedSketch.
 */
import { lazy, Suspense, useCallback, useRef, useState, type ComponentProps } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { keepFormattedSketch, SKETCH_TITLE_LIMIT } from '@/lib/keptSketch';
import { useIsNear } from '@/lib/use-is-near';
import { cn } from '@/lib/utils';

import {
  isFieldKind,
  sketchPlaceholderKeys,
  sketchTitlePlaceholderKeys,
  sketchSizeStyles,
  type SketchKind,
  type SketchSize,
  type SketchTextKind,
} from '../../lib/sketchChoices';
import type { SketchControls } from '../../lib/sketchEditor';
import {
  countSketchFieldWords,
  sketchFieldsMarkdown,
  type SketchFieldValues,
} from '../../lib/sketchFields';
import type { SketchTool } from '../../lib/sketchTools';

import { useSketchTranslation } from '../../registerSketchTranslations';
import type { SketchSnapshot } from './LandingSketchEditor';
import { LandingSketchFields } from './LandingSketchFields';
import { SketchLinkRow } from './LandingSketchRows';
import { LandingSketchToolbar } from './LandingSketchToolbar';

/** The story field, loaded on its own so TipTap stays out of the home page's first load. */
const LandingSketchEditor = lazy(() =>
  import('./LandingSketchEditor').then((module) => ({ default: module.LandingSketchEditor })),
);

/** How near the screen the band must come before its editor downloads: about one screen. */
const EDITOR_LOAD_MARGIN = '800px';

/** The row open under the bar, if any. */
type OpenRow = 'none' | 'link';

/** The snapshot before the editor has loaded. */
const emptySnapshot: SketchSnapshot = { words: 0, pressed: [], isEmpty: true };

/**
 * The field that holds the story field's place while it loads: the same height and prompt.
 *
 * @param props.prompt - the layout's prompt
 * @returns the placeholder
 */
function LoadingField({ prompt }: { prompt: string }) {
  return <p className="m-0 min-h-[140px] font-story type-reading text-ink-muted">{prompt}</p>;
}

/**
 * The story field: the editor once the band is near the screen, and its place held until then.
 *
 * @param props.isNear - true once the editor's code may download
 * @param props - the rest goes to the editor as it is
 * @returns the field
 */
function SketchField({
  isNear,
  ...editorProps
}: { isNear: boolean } & ComponentProps<typeof LandingSketchEditor>) {
  const waiting = <LoadingField prompt={editorProps.placeholder} />;
  if (!isNear) return waiting;
  return (
    <Suspense fallback={waiting}>
      <LandingSketchEditor {...editorProps} />
    </Suspense>
  );
}

/**
 * The editor's state and what the bar's presses do.
 *
 * @returns the state and the handlers
 */
function useSketchState() {
  const { t } = useSketchTranslation();
  const controlsRef = useRef<SketchControls | null>(null);
  // A poem's Centre (board D15): only the look changes, so it lives here, not in the text.
  const [isCentred, setIsCentred] = useState(false);
  const [isReady, setIsReady] = useState(false);
  const [snapshot, setSnapshot] = useState<SketchSnapshot>(emptySnapshot);
  const [openRow, setOpenRow] = useState<OpenRow>('none');
  const [isMoreOpen, setIsMoreOpen] = useState(false);
  const onReady = useCallback((controls: SketchControls) => {
    controlsRef.current = controls;
    setIsReady(true);
  }, []);
  /** Runs a tool; Link opens its row, Centre flips the poem's look, Character adds a name. */
  function onTool(tool: SketchTool) {
    const controls = controlsRef.current;
    if (controls === null) return;
    if (tool === 'link') {
      setOpenRow((open) => (open === 'link' ? 'none' : 'link'));
      return;
    }
    if (tool === 'centre') {
      setIsCentred((centred) => !centred);
      return;
    }
    if (tool === 'character') {
      controls.startSpeech(t('nameWord'));
      return;
    }
    controls.runTool(tool);
  }
  /** Sets the link on the selected words; false when the address isn't allowed. */
  function onAddLink(address: string): boolean {
    return controlsRef.current?.setLink(address) ?? false;
  }
  return {
    controlsRef,
    isReady,
    isCentred,
    // The bar's pressed tools: the editor's own, and Centre, which only the look knows.
    pressed: isCentred ? [...snapshot.pressed, 'centre' as const] : snapshot.pressed,
    snapshot,
    setSnapshot,
    openRow,
    setOpenRow,
    onReady,
    onTool,
    onAddLink,
    isMoreOpen,
    toggleMore: () => setIsMoreOpen((open) => !open),
  };
}

/**
 * The editor's foot: the word count and Join free.
 *
 * @param props.words - the word count
 * @param props.button - the join link's words, from the CMS
 * @param props.isQuiet - true where the page already has a main button beside the editor
 * @param props.onJoin - keeps the sketch on the way to the sign-up
 * @returns the foot
 */
function SketchFooter({
  words,
  button,
  isQuiet,
  onJoin,
}: {
  words: number;
  button: string;
  isQuiet: boolean;
  onJoin: () => void;
}) {
  const { t } = useSketchTranslation();
  return (
    <div className="flex flex-wrap items-center gap-3 px-4 py-3">
      <p
        className="m-0 max-w-none flex-1 type-meta whitespace-nowrap text-ink-muted"
        aria-live="polite"
      >
        {t('words', { count: words })}
      </p>
      <Link
        to="/sign-up"
        onClick={onJoin}
        className={buttonClassName({ variant: isQuiet ? 'secondary' : 'primary' })}
      >
        {button}
      </Link>
    </div>
  );
}

/**
 * The title's field, whose prompt follows the layout.
 *
 * @returns the hidden label and the field
 */
function SketchTitle({
  kind,
  title,
  onChange,
}: {
  kind: SketchKind;
  title: string;
  onChange: (title: string) => void;
}) {
  const { t } = useSketchTranslation();
  return (
    <>
      <label htmlFor="landing-sketch-title" className="sr-only">
        {t('titleLabel')}
      </label>
      <input
        id="landing-sketch-title"
        value={title}
        maxLength={SKETCH_TITLE_LIMIT}
        onChange={(event) => onChange(event.target.value)}
        placeholder={t(sketchTitlePlaceholderKeys[kind])}
        className="w-full border-0 bg-transparent p-0 font-story type-heading font-semibold text-ink-heading placeholder:text-ink-muted"
      />
    </>
  );
}

/**
 * What the visitor chose and typed outside the story field: title, layout, size and boxes.
 *
 * @returns the choices; textKind is the text field's last layout while a layout with boxes is open
 */
function useSketchChoices() {
  const [title, setTitle] = useState('');
  const [kind, setKind] = useState<SketchKind>('prose');
  const [textKind, setTextKind] = useState<SketchTextKind>('prose');
  const [size, setSize] = useState<SketchSize>('medium');
  const [fields, setFields] = useState<SketchFieldValues>({});
  /** Opens a layout; what was typed in the others stays. */
  function pickKind(picked: SketchKind) {
    setKind(picked);
    if (!isFieldKind(picked)) setTextKind(picked);
  }
  return { title, setTitle, kind, textKind, pickKind, size, setSize, fields, setFields };
}

/**
 * Keeps the sketch on the way to the sign-up; a visitor who never joins leaves nothing.
 *
 * @param choices - the title, the layout and the boxes
 * @param sketch - the story field's state
 * @returns the function the join link calls
 */
function useKeepSketch(
  { kind, title, fields }: ReturnType<typeof useSketchChoices>,
  { controlsRef }: ReturnType<typeof useSketchState>,
) {
  const { t } = useSketchTranslation();
  return () => {
    // A layout with boxes is kept as prose with a heading for each box.
    if (isFieldKind(kind)) {
      const body = sketchFieldsMarkdown(kind, fields, (name) => t(`fields.${name}`));
      keepFormattedSketch({ title, body, layout: 'prose' });
      return;
    }
    const body = controlsRef.current?.markdown(kind) ?? '';
    keepFormattedSketch({ title, body, layout: kind });
  };
}

/**
 * Renders the small editor.
 *
 * @param props.button - the join link's words, from the CMS
 * @param props.isWide - true when it fills a whole band (the Write page's hero)
 * @returns the editor
 */
export function LandingWriteSketch({
  button,
  isWide = false,
}: {
  button: string;
  isWide?: boolean;
}) {
  const { t } = useSketchTranslation();
  const choices = useSketchChoices();
  const { title, kind, textKind, size, fields } = choices;
  const sketch = useSketchState();
  const keepIt = useKeepSketch(choices, sketch);
  // SPEED-2: the editor's code (about 130 KB) downloads only once the band nears the screen.
  const band = useRef<HTMLDivElement>(null);
  const isNear = useIsNear(band, EDITOR_LOAD_MARGIN);
  const words = isFieldKind(kind) ? countSketchFieldWords(kind, fields) : sketch.snapshot.words;
  return (
    <div
      ref={band}
      className="flex min-w-0 flex-col overflow-hidden rounded-card bg-story-paper text-ink"
    >
      <LandingSketchToolbar
        kind={kind}
        onKindChange={choices.pickKind}
        size={size}
        onSizeChange={choices.setSize}
        pressed={sketch.pressed}
        isReady={sketch.isReady}
        onTool={sketch.onTool}
        isMoreOpen={sketch.isMoreOpen}
        onMoreToggle={sketch.toggleMore}
      />
      {sketch.openRow === 'link' && !isFieldKind(kind) ? (
        <SketchLinkRow onAdd={sketch.onAddLink} onClose={() => sketch.setOpenRow('none')} />
      ) : null}
      <div
        className={cn('flex flex-col gap-3 p-5 sm:p-8', isWide && 'mx-auto w-full max-w-[864px]')}
      >
        <SketchTitle kind={kind} title={title} onChange={choices.setTitle} />
        {isFieldKind(kind) && (
          <LandingSketchFields kind={kind} values={fields} onChange={choices.setFields} />
        )}
        <div hidden={isFieldKind(kind)}>
          <SketchField
            isNear={isNear}
            label={t('textLabel')}
            placeholder={t(sketchPlaceholderKeys[textKind])}
            layout={textKind}
            isCentred={sketch.isCentred}
            sizeStyle={sketchSizeStyles[size]}
            onReady={sketch.onReady}
            onChange={sketch.setSnapshot}
          />
        </div>
      </div>
      <SketchFooter words={words} button={button} isQuiet={isWide} onJoin={keepIt} />
    </div>
  );
}
