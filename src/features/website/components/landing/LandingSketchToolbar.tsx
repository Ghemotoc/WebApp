/**
 * LandingSketchToolbar: the bar on top of the home page's try-it editor (board A02's mini
 * editor; Robert, 12 Dec 2026: "the mini writer did not copy all the features that we have in
 * the design canvas"). In the board's order: Prose, Poem and Play, then Bold, Italic, Heading,
 * Quote, List, Scene break, Link and Undo (no Picture until members
 * can add pictures, Robert, 13 Dec 2026), then Aa at the right. Under 600 px the bar
 * keeps Bold, Italic, Heading and Undo, and More shows the rest (board A02 at 390 px). Since
 * S1-E11-85 the layouts are five; Recipe and How-to are filled in box by box, so they show no
 * formatting and no Aa.
 *
 * Each tool is a 36 px button with its line icon and its name for screen readers; the ones that
 * format the caret's place show as pressed (aria-pressed). Until the editor has loaded, a press
 * does nothing (aria-disabled), which lasts a moment after the page draws.
 * Who uses it: LandingWriteSketch. What it calls: CompactSegments and the icons.
 */
import type { ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { CompactSegments } from '@/components/ui/CompactSegments';
import {
  AlignCentreIcon,
  BoldIcon,
  HeadingIcon,
  ItalicIcon,
  LinkIcon,
  ListIcon,
  PoemTitleIcon,
  QuoteIcon,
  StanzaIcon,
} from '@/features/writing/components/EditorToolbarIcons';

import { useSketchTranslation } from '../../registerSketchTranslations';

import {
  isFieldKind,
  nextSketchSize,
  sketchKinds,
  type SketchKind,
  type SketchSize,
  type SketchTextKind,
} from '../../lib/sketchChoices';
import {
  phoneSketchTools,
  pressableSketchTools,
  sketchToolsByLayout,
  wordSketchTools,
  type SketchTool,
} from '../../lib/sketchTools';

/** Each icon tool's line icon; the play's tools are words (wordSketchTools). */
const toolIcons: Partial<Record<SketchTool, ReactNode>> = {
  bold: <BoldIcon />,
  italic: <ItalicIcon />,
  heading: <HeadingIcon />,
  quote: <QuoteIcon />,
  list: <ListIcon />,
  sceneBreak: <StanzaIcon />,
  poemTitle: <PoemTitleIcon />,
  stanzaBreak: <StanzaIcon />,
  centre: <AlignCentreIcon />,
  link: <LinkIcon />,
  undo: <ActionIcon name="undo" size={18} />,
};

/** One tool button's look: 36 px, the field corner, a tint on hover, Revolver when pressed. */
const toolClassName =
  'inline-flex h-9 min-w-9 items-center justify-center rounded-field px-2 text-ink-heading ' +
  'hover:bg-tint aria-pressed:bg-chip-on aria-pressed:text-chip-on-text';

/** What the bar needs. */
export interface LandingSketchToolbarProps {
  kind: SketchKind;
  onKindChange: (kind: SketchKind) => void;
  size: SketchSize;
  onSizeChange: (size: SketchSize) => void;
  /** The tools pressed where the caret is. */
  pressed: readonly SketchTool[];
  /** False while the editor loads: the tools don't act yet. */
  isReady: boolean;
  onTool: (tool: SketchTool) => void;
  /** On phones, whether More shows the rest of the tools. */
  isMoreOpen: boolean;
  onMoreToggle: () => void;
}

/**
 * One tool button.
 *
 * @param props.tool - the tool
 * @returns the button
 */
function ToolButton({
  tool,
  bar,
}: {
  tool: SketchTool;
  bar: LandingSketchToolbarProps;
}): ReactNode {
  const { t } = useSketchTranslation();
  const isPressable = pressableSketchTools.includes(tool);
  const isWord = wordSketchTools.includes(tool);
  // Under 600 px only the phone's tools show, unless More is open.
  const phoneHidden =
    !phoneSketchTools.includes(tool) && !bar.isMoreOpen ? 'max-[599px]:hidden' : '';
  return (
    <button
      type="button"
      aria-label={t(`tools.${tool}`)}
      // The tool's name shows under it on hover and focus (index.css; Robert, 13 Dec 2026).
      data-hover-label={isWord ? undefined : t(`tools.${tool}`)}
      aria-pressed={isPressable ? bar.pressed.includes(tool) : undefined}
      aria-disabled={bar.isReady ? undefined : true}
      // Keep the caret in the text: a press must not move focus before the command runs.
      onMouseDown={(event) => event.preventDefault()}
      onClick={() => bar.onTool(tool)}
      className={`${toolClassName} ${phoneHidden}`}
    >
      {isWord ? (
        <span aria-hidden="true" className="type-label">
          {t(`tools.${tool}`)}
        </span>
      ) : (
        toolIcons[tool]
      )}
    </button>
  );
}

/**
 * The formatting tools of a text layout, then More on phones.
 *
 * @param props.kind - prose, poem or play
 * @param props.bar - the bar's own props
 * @returns the group of tools
 */
function FormattingTools({ kind, bar }: { kind: SketchTextKind; bar: LandingSketchToolbarProps }) {
  const { t } = useSketchTranslation();
  return (
    <div role="group" aria-label={t('toolbarLabel')} className="flex flex-wrap items-center gap-1">
      {/* The bar changes with the layout, as the chapter editor's does (sketchToolsByLayout). */}
      {sketchToolsByLayout[kind].map((tool) => (
        <ToolButton key={tool} tool={tool} bar={bar} />
      ))}
      <button
        type="button"
        aria-label={t('more')}
        data-hover-label={t('more')}
        aria-expanded={bar.isMoreOpen}
        onClick={bar.onMoreToggle}
        className={`${toolClassName} min-[600px]:hidden`}
      >
        <ActionIcon name="more" size={18} />
      </button>
    </div>
  );
}

/**
 * Aa, which steps the text size.
 *
 * @returns the button
 */
function TextSizeButton({
  size,
  onSizeChange,
}: Pick<LandingSketchToolbarProps, 'size' | 'onSizeChange'>) {
  const { t } = useSketchTranslation();
  // "Aa" is a picture of the action; the button's name says what it is and the size now.
  const name = t('textSize', { size: t(`sizes.${size}`) });
  return (
    <button
      type="button"
      aria-label={name}
      data-hover-label={name}
      data-hover-label-align="end"
      onClick={() => onSizeChange(nextSketchSize[size])}
      className="ml-auto inline-flex min-h-11 items-center rounded-field px-3 type-label text-ink-heading hover:bg-tint"
    >
      <span aria-hidden="true">Aa</span>
    </button>
  );
}

/**
 * Renders the bar.
 *
 * @param props - see LandingSketchToolbarProps
 * @returns the bar
 */
export function LandingSketchToolbar(props: LandingSketchToolbarProps) {
  const { t } = useSketchTranslation();
  const { kind, onKindChange, size, onSizeChange } = props;
  return (
    <div className="flex flex-wrap items-center gap-2 px-2 py-3 sm:px-4">
      <CompactSegments<SketchKind>
        legend={t('layoutLabel')}
        name="landing-sketch-layout"
        options={sketchKinds.map((value) => ({ value, label: t(value) }))}
        value={kind}
        onChange={onKindChange}
        isTightOnPhones
      />
      {!isFieldKind(kind) && (
        <>
          <FormattingTools kind={kind} bar={props} />
          <TextSizeButton size={size} onSizeChange={onSizeChange} />
        </>
      )}
    </div>
  );
}
