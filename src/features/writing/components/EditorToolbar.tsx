/**
 * EditorToolbar: the formatting bar above the chapter's paper (story S1-E3-02a; board D05, user
 * story 5.5).
 *
 * From 1024 px it runs across the top of the white paper over a hairline, its 44 px buttons
 * centred with the 12 px corner and the selected fill while pressed (NEWLOOK-7b, kit .edtools and
 * .tool). In board order: Bold, Italic, Heading, Quote, List, Link and Footnote ("fn",
 * Ctrl+Alt+F, pressed while a note is open; BOOKS-D05b, board D13), then Insert (a "+" that opens
 * Picture, Video link, Scene break, Drawing and Music, ChapterInsertControls; the board draws
 * Scene break, Picture and Embed as their own buttons, docs/board-fixes.md, D05). Undo left the
 * bar with the new look (the board draws none; Ctrl+Z still undoes). The chapter's layout is in
 * the editor's bar (EditorBar). Below 1024 px a last button opens the chapter's plan as a sheet,
 * and the bar floats just above the on-screen keyboard (EditorToolbarDock).
 * Every formatting button has an accessible name, a title with its shortcut, aria-keyshortcuts,
 * aria-pressed (for the toggles) and a focus ring; the formatting buttons are one tab stop with
 * the arrow keys moving between them (WCAG 2.1.1), and the controls after them each have
 * their own tab stop. Scene break keeps its shortcut (Ctrl+Enter) in the text.
 * In a play (LAYOUTS-2, board D14) the bar is "Formatting, play layout": Bold and Italic, then the
 * block buttons "Act or scene", "Character", "Line" and "Direction" (pressed for the block with
 * the caret), then fn; on phones Italic, "Scene", "Name", "Line" and "Direction".
 * Headings, quotes, lists, links and Insert are left out of a play's bar.
 * In a poem (LAYOUTS-4, board D15) the bar is "Formatting, poem layout": Bold, Italic, Poem title
 * (H, a level-3 heading that starts another poem in the chapter), Indent, Outdent, Stanza break,
 * Align left and Centre (pressed for the poem's alignment), Link and fn (no Insert); on phones
 * Italic, Indent, Outdent, Stanza break, Centre and fn.
 * In a song (S1-E3-27, board D34) Verse, Chorus and Bridge take the place of the poem's line and
 * alignment buttons; the keys and the "This poem" box still do that work. In an audio drama
 * (S1-E3-26, board D35) Sound and Music follow Direction.
 * Who uses it: EditorToolbarDock. What it calls: ChapterInsertControls, setPlayBlockKind() and
 * the poem commands (indentPoemLine(), breakPoemStanza()).
 */
import type { ScriptKind } from '@/lib/chapter-script-blocks';
import { songPartKinds, soundKinds, type LayoutWords, type SongPartKind } from '@/lib/layout-words';
import type { Editor } from '@tiptap/react';
import { useState, type KeyboardEvent, type ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';

import type { PoemAlignmentState } from '../hooks/usePoemAlignment';
import { breakPoemStanza, indentPoemLine } from '../lib/poemCommands';
import { setPlayBlockKind, type PlayBlockKind } from '../lib/playCommands';
import { setScriptKind } from '../lib/scriptMode';
import { toggleSongPart } from '../lib/songParts';

import { ChapterInsertControls } from './ChapterInsertControls';
import { HistoryButton } from './HistoryButton';
import {
  AlignCentreIcon,
  AlignLeftIcon,
  BoldIcon,
  HeadingIcon,
  IndentIcon,
  ItalicIcon,
  LinkIcon,
  ListIcon,
  OutdentIcon,
  PoemTitleIcon,
  QuoteIcon,
  StanzaIcon,
} from './EditorToolbarIcons';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The formatting buttons' keys in the locale file. */
type FormattingKey = 'bold' | 'italic' | 'heading' | 'quote' | 'list' | 'link' | 'footnote';

/** A poem's own buttons (LAYOUTS-4, board D15). */
type PoemButtonKey = 'poemTitle' | 'indent' | 'outdent' | 'stanza' | 'alignLeft' | 'alignCentre';

/** The play's block buttons (LAYOUTS-2): an act or scene, a character's name, a line, a direction. */
type PlayButtonKey = 'act' | 'name' | 'line' | 'direction' | 'sound' | 'music';

/** A film script's line buttons (S1-E3-25). "How it is said" has no button: "(" makes it. */
type ScriptButtonKey = 'scene' | 'action' | 'character' | 'dialogue' | 'transition';

/** One button: its key in the locale file, its icon, what it does and whether it is "on". */
interface ToolbarAction {
  key: FormattingKey | PlayButtonKey | PoemButtonKey | ScriptButtonKey | SongPartKind;
  /** The machine-readable shortcut (aria-keyshortcuts); the title shows the locale's text. */
  keyshortcuts?: string;
  icon: ReactNode;
  run: (editor: Editor) => void;
  isOn?: (editor: Editor) => boolean;
  /** Extra classes: a button the phone's bar leaves out (board D14). */
  className?: string;
  /** A play's block button (a word, not an icon): which block it makes. */
  playKey?: PlayButtonKey;
  /** A script's line button, a word too: which kind of line it makes. */
  scriptKey?: ScriptButtonKey;
  /** A song's button, a word too: which name it puts over the stanza (S1-E3-27). */
  songKey?: SongPartKind;
}

/** What the toolbar needs. */
export interface EditorToolbarProps {
  editor: Editor;
  onLink: () => void;
  /** Puts a footnote at the cursor and opens its note (BOOKS-D05b). */
  onFootnote: () => void;
  /** True while a footnote's note is open: the fn button shows as pressed (board D13). */
  isFootnoteOpen: boolean;
  /** The chapter's row ID, for the Insert menu's pictures (S1-E3-09). */
  chapterId: string;
  /** Opens the chapter's plan as a sheet; the button shows below 1024 px only. */
  onOpenPlan: () => void;
  /** Opens History, the chapter's earlier versions (board D20, NEWLOOK-7b). */
  onOpenHistory: () => void;
  /** The timer's button (TimerButton, S1-E3-30), right after History. */
  timerButton?: ReactNode;
  /** The kind of play block the caret is in, or null when the chapter isn't a play (LAYOUTS-2). */
  playKind: PlayBlockKind | null;
  /** True when the chapter's layout is Play: the bar shows the play's buttons. */
  isPlay: boolean;
  /** The kind of script line the caret is in, or null outside a script (S1-E3-25). */
  scriptKind: ScriptKind | null;
  /** True when the chapter's layout is Script: the bar shows the script's buttons. */
  isScript: boolean;
  /** A poem's alignment and its change (LAYOUTS-4), or null when the chapter isn't a poem. */
  poemAlignment: PoemAlignmentState | null;
  /** True when the play has Sound and Music (S1-E3-26). */
  hasSound?: boolean;
  /** A song's words and the part the caret is in (S1-E3-27); null or nothing for another poem. */
  song?: SongBar | null;
}

/** What a song's buttons need. */
export interface SongBar {
  words: LayoutWords;
  /** The part of the stanza with the caret, or null. */
  kind: SongPartKind | null;
}

/** What the toolbar's own buttons open. */
interface ToolbarOpeners {
  onLink: () => void;
  onFootnote: () => void;
  isFootnoteOpen: boolean;
}

/** Bold (Ctrl+B), the first button of both bars. */
const boldAction: ToolbarAction = {
  key: 'bold',
  keyshortcuts: 'Control+B',
  icon: <BoldIcon />,
  run: (editor) => editor.chain().focus().toggleBold().run(),
  isOn: (editor) => editor.isActive('bold'),
};

/** Italic (Ctrl+I). */
const italicAction: ToolbarAction = {
  key: 'italic',
  keyshortcuts: 'Control+I',
  icon: <ItalicIcon />,
  run: (editor) => editor.chain().focus().toggleItalic().run(),
  isOn: (editor) => editor.isActive('italic'),
};

/** Footnote (Ctrl+Alt+F), pressed while a note is open (board D13). */
function footnoteAction({
  onFootnote,
  isFootnoteOpen,
}: Omit<ToolbarOpeners, 'onLink'>): ToolbarAction {
  return {
    key: 'footnote',
    keyshortcuts: 'Control+Alt+F',
    icon: <ActionIcon name="footnote" size={20} />,
    run: () => onFootnote(),
    isOn: () => isFootnoteOpen,
  };
}

/**
 * The actions, in board order.
 *
 * @param openers - opens the link dialog and adds a footnote
 * @returns the list
 */
function toolbarActions({ onLink, onFootnote, isFootnoteOpen }: ToolbarOpeners): ToolbarAction[] {
  return [
    boldAction,
    italicAction,
    {
      key: 'heading',
      keyshortcuts: 'Control+Alt+2',
      icon: <HeadingIcon />,
      run: (editor) => editor.chain().focus().toggleHeading({ level: 2 }).run(),
      isOn: (editor) => editor.isActive('heading'),
    },
    {
      key: 'quote',
      keyshortcuts: 'Control+Shift+9',
      icon: <QuoteIcon />,
      run: (editor) => editor.chain().focus().toggleBlockquote().run(),
      isOn: (editor) => editor.isActive('blockquote'),
    },
    {
      key: 'list',
      keyshortcuts: 'Control+Shift+8',
      icon: <ListIcon />,
      run: (editor) => editor.chain().focus().toggleBulletList().run(),
      isOn: (editor) => editor.isActive('bulletList'),
    },
    linkAction(onLink),
    footnoteAction({ onFootnote, isFootnoteOpen }),
  ];
}

/** Link (Ctrl+K), pressed while the caret is in one. */
function linkAction(onLink: () => void): ToolbarAction {
  return {
    key: 'link',
    keyshortcuts: 'Control+K',
    icon: <LinkIcon />,
    run: () => onLink(),
    isOn: (editor) => editor.isActive('link'),
  };
}

/** The poem's line buttons (board D15): Poem title, Indent, Outdent and Stanza break. */
const poemLineActions: ToolbarAction[] = [
  {
    key: 'poemTitle',
    keyshortcuts: 'Control+Alt+3',
    icon: <PoemTitleIcon />,
    run: (editor) => editor.chain().focus().toggleHeading({ level: 3 }).run(),
    isOn: (editor) => editor.isActive('heading', { level: 3 }),
    className: 'max-lg:hidden',
  },
  {
    key: 'indent',
    keyshortcuts: 'Tab',
    icon: <IndentIcon />,
    run: (editor) => {
      editor.commands.focus();
      indentPoemLine(editor, 1);
    },
  },
  {
    key: 'outdent',
    keyshortcuts: 'Shift+Tab',
    icon: <OutdentIcon />,
    run: (editor) => {
      editor.commands.focus();
      indentPoemLine(editor, -1);
    },
  },
  { key: 'stanza', icon: <StanzaIcon />, run: (editor) => void breakPoemStanza(editor) },
];

/**
 * A poem's buttons (board D15). The phone's bar leaves out Bold, Poem title, Align left and Link.
 *
 * @param openers - opens the link dialog and the footnote's note
 * @param alignment - the poem's alignment and its change
 * @returns the list
 */
function poemActions(openers: ToolbarOpeners, alignment: PoemAlignmentState): ToolbarAction[] {
  return [
    { ...boldAction, className: 'max-lg:hidden' },
    italicAction,
    ...poemLineActions,
    {
      key: 'alignLeft',
      icon: <AlignLeftIcon />,
      run: () => alignment.change('left'),
      isOn: () => alignment.alignment === 'left',
      className: 'max-lg:hidden',
    },
    {
      key: 'alignCentre',
      icon: <AlignCentreIcon />,
      run: () => alignment.change('centre'),
      isOn: () => alignment.alignment === 'centre',
    },
    { ...linkAction(openers.onLink), className: 'max-lg:hidden' },
    footnoteAction(openers),
  ];
}

/**
 * The bar's buttons for the chapter's layout.
 *
 * @param props - the toolbar's props
 * @returns a play's, a poem's or prose's buttons
 */
function actionsFor(props: EditorToolbarProps): ToolbarAction[] {
  if (props.isPlay) return playActions(props, props.playKind, props.hasSound === true);
  if (props.isScript) return scriptActions(props, props.scriptKind);
  if (props.song != null) return songActions(props, props.song);
  if (props.poemAlignment !== null) return poemActions(props, props.poemAlignment);
  return toolbarActions(props);
}

/**
 * A song's buttons (S1-E3-27, board D34): Bold, Italic, the three names, Link and fn. The phone's
 * bar leaves out Bold and Link, as a poem's does.
 *
 * @param openers - opens the link dialog and the footnote's note
 * @param song - the words to write and the part the caret is in
 * @returns the list
 */
function songActions(openers: ToolbarOpeners, song: SongBar): ToolbarAction[] {
  const partButton = (key: SongPartKind): ToolbarAction => ({
    key,
    songKey: key,
    icon: null,
    run: (editor) => void toggleSongPart(editor, key, song.words),
    isOn: () => song.kind === key,
  });
  return [
    { ...boldAction, className: 'max-lg:hidden' },
    italicAction,
    ...songPartKinds.map(partButton),
    { ...linkAction(openers.onLink), className: 'max-lg:hidden' },
    footnoteAction(openers),
  ];
}

/** The bar's name for screen readers: which layout's formatting it is. */
function toolbarLabelKey(props: EditorToolbarProps): string {
  if (props.isPlay) return 'play.toolbarLabel';
  if (props.isScript) return 'script.toolbarLabel';
  if (props.poemAlignment !== null) return 'poem.toolbarLabel';
  return 'toolbar.label';
}

/** True when the caret's block is of one of these kinds (an act and a scene share one button). */
function isKind(kind: PlayBlockKind | null, wanted: PlayBlockKind[]): boolean {
  return kind !== null && wanted.includes(kind);
}

/**
 * A play's buttons (board D14): Bold and Italic, the four block buttons, then fn. The phone's bar
 * leaves out Bold and fn. An audio drama has Sound and Music after Direction (board D35).
 *
 * @param openers - opens the footnote's note
 * @param playKind - the block the caret is in
 * @param hasSound - true in an audio drama
 * @returns the list
 */
function playActions(
  openers: ToolbarOpeners,
  playKind: PlayBlockKind | null,
  hasSound: boolean,
): ToolbarAction[] {
  const blockButton = (
    key: PlayButtonKey,
    run: (editor: Editor) => void,
    kinds: PlayBlockKind[],
  ): ToolbarAction => ({ key, playKey: key, icon: null, run, isOn: () => isKind(playKind, kinds) });
  return [
    { ...boldAction, className: 'max-lg:hidden' },
    italicAction,
    // "Act or scene": an act, pressed again a scene, then an act again.
    blockButton('act', (editor) => setPlayBlockKind(editor, playKind === 'act' ? 'scene' : 'act'), [
      'act',
      'scene',
    ]),
    blockButton('name', (editor) => setPlayBlockKind(editor, 'name'), ['name']),
    blockButton('line', (editor) => setPlayBlockKind(editor, 'line'), ['line']),
    blockButton('direction', (editor) => setPlayBlockKind(editor, 'direction'), ['direction']),
    ...(hasSound ? soundKinds : []).map((kind) =>
      blockButton(kind, (editor) => setPlayBlockKind(editor, kind), [kind]),
    ),
    { ...footnoteAction(openers), className: 'max-lg:hidden' },
  ];
}

/**
 * A script's buttons (S1-E3-25): Bold and Italic, the five kinds of line, then fn. The phone's bar
 * leaves out Bold and fn. A bracket line shows as Dialogue pressed.
 *
 * @param openers - opens the footnote's note
 * @param scriptKind - the line the caret is in
 * @returns the list
 */
function scriptActions(openers: ToolbarOpeners, scriptKind: ScriptKind | null): ToolbarAction[] {
  const pressed = scriptKind === 'bracket' ? 'dialogue' : scriptKind;
  const lineButton = (key: ScriptButtonKey): ToolbarAction => ({
    key,
    scriptKey: key,
    icon: null,
    run: (editor) => setScriptKind(editor, key),
    isOn: () => pressed === key,
  });
  return [
    { ...boldAction, className: 'max-lg:hidden' },
    italicAction,
    lineButton('scene'),
    lineButton('action'),
    lineButton('character'),
    lineButton('dialogue'),
    lineButton('transition'),
    { ...footnoteAction(openers), className: 'max-lg:hidden' },
  ];
}

/** A script line button's word. */
function ScriptButtonWords({ actionKey }: { actionKey: ScriptButtonKey }) {
  const { t } = useEditorTranslation();
  return <span>{t(`script.blocks.${actionKey}`)}</span>;
}

/** A song's button's word. */
function SongButtonWords({ actionKey }: { actionKey: SongPartKind }) {
  const { t } = useEditorTranslation();
  return <span>{t(`poem.parts.${actionKey}`)}</span>;
}

/** A play's block button's words: the board's full name from 1024 px, the short one below. */
function PlayButtonWords({ actionKey }: { actionKey: PlayButtonKey }) {
  const { t } = useEditorTranslation();
  return (
    <>
      <span className="max-lg:hidden">{t(`play.blocks.${actionKey}`)}</span>
      <span className="lg:hidden">{t(`play.blocksShort.${actionKey}`)}</span>
    </>
  );
}

/** The 44 px plan button at the end of the phone's bar, named by its label. */
function ToolButton(props: {
  label: string;
  onClick: () => void;
  children: ReactNode;
  className?: string;
}) {
  return (
    <button
      type="button"
      aria-label={props.label}
      // The quick hover label (index.css), in place of the browser's slower title tooltip.
      data-hover-label={props.label}
      onClick={props.onClick}
      className={`inline-flex size-10 lg:size-11 items-center justify-center rounded-field text-ink-heading hover:bg-tint ${props.className ?? ''}`}
    >
      {props.children}
    </button>
  );
}

/**
 * Renders the toolbar.
 *
 * @returns the bar with its buttons
 */
export function EditorToolbar(props: EditorToolbarProps) {
  const { editor, chapterId, onOpenPlan, isPlay, isScript, poemAlignment } = props;
  const { t } = useEditorTranslation();
  const actions = actionsFor(props);
  // A play's and a poem's phone bars are one line (boards D14 and D15).
  const isOneLineOnPhones = isPlay || isScript || poemAlignment !== null;
  // One tab stop: Tab lands on the remembered button, the arrow keys move along the bar.
  const [focusedIndex, setFocusedIndex] = useState(0);

  /** Left and right (or up and down) move between buttons; Home and End jump to the ends. */
  function handleKeyDown(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
    let next: number | null = null;
    if (step !== undefined) next = (index + step + actions.length) % actions.length;
    if (event.key === 'Home') next = 0;
    if (event.key === 'End') next = actions.length - 1;
    if (next === null) return;
    event.preventDefault();
    setFocusedIndex(next);
    document.getElementById(`chapter-toolbar-${actions[next]?.key ?? ''}`)?.focus();
  }

  return (
    <div
      role="toolbar"
      aria-label={t(toolbarLabelKey(props))}
      // From 1024 px the bar runs across the top of the paper over a hairline, its buttons
      // centred (kit .edtools); below, it is the floating pill, scrolling sideways if need be. The
      // pill's fill is spelled out: box-surface is a plain class, so "max-lg:box-surface" drew
      // nothing and the text showed through (S1-E3-19).
      className={`flex items-center gap-1 max-lg:border max-lg:border-border max-lg:bg-surface max-lg:rounded-full max-lg:p-1 lg:justify-center lg:border-b lg:border-hairline lg:p-2 ${isOneLineOnPhones ? 'flex-wrap max-lg:flex-nowrap max-lg:overflow-x-auto' : 'flex-wrap'}`}
    >
      {actions.map((action, index) => (
        <ToolbarActionButton
          key={action.key}
          action={action}
          editor={editor}
          isFocusTarget={index === focusedIndex}
          onKeyDown={(event) => handleKeyDown(event, index)}
          onFocus={() => setFocusedIndex(index)}
        />
      ))}
      {/* Insert is for prose: a play has no pictures or cards between its speeches, and the
          poem's bar (board D15) has none either. */}
      {!isPlay && !isScript && poemAlignment === null && (
        <ChapterInsertControls editor={editor} chapterId={chapterId} />
      )}
      {/* History at the end of the bar, after a thin line (boards D05 and D20). */}
      <HistoryButton
        isPressed={false}
        isIconOnly={props.hasSound === true || isScript}
        onClick={props.onOpenHistory}
      />
      {/* The timer, right after History (S1-E3-30, board D29). */}
      {props.timerButton}
      {/* The plan: beside the paper from 1024 px, a sheet below (board D05, tablets and phones). */}
      <ToolButton label={t('toolbar.plan')} onClick={onOpenPlan} className="lg:hidden">
        <ActionIcon name="list" size={20} />
      </ToolButton>
    </div>
  );
}

/**
 * An icon button's hover label: its name, with its keys where it has any ("Indent (Tab)").
 *
 * @param t - the editor's translations
 * @param name - the button's name, or undefined for a word button (named by its words)
 * @param action - the button
 * @returns the hover label, or undefined for a word button
 */
function buttonTitle(
  t: ReturnType<typeof useEditorTranslation>['t'],
  name: string | undefined,
  action: ToolbarAction,
): string | undefined {
  if (name === undefined) return undefined;
  if (action.keyshortcuts === undefined && action.key !== 'stanza') return name;
  return t('toolbar.withShortcut', { name, keys: t(`toolbar.keys.${action.key}`) });
}

/** The buttons named by their label in toolbar.*, not by a word on them. */
type IconKey = FormattingKey | PoemButtonKey;

/** True for a button that shows a word: a play's, a script's or a song's. */
function isWordButton({ playKey, scriptKey, songKey }: ToolbarAction): boolean {
  return playKey !== undefined || scriptKey !== undefined || songKey !== undefined;
}

/** What a button shows: its icon, or the word of a play's or a script's block. */
function ButtonFace({ action }: { action: ToolbarAction }) {
  if (action.playKey !== undefined) return <PlayButtonWords actionKey={action.playKey} />;
  if (action.songKey !== undefined) return <SongButtonWords actionKey={action.songKey} />;
  if (action.scriptKey !== undefined) return <ScriptButtonWords actionKey={action.scriptKey} />;
  return action.icon;
}

/**
 * One formatting or block button: an icon in a 44 px square with the 12 px corner, or a play
 * block's words in a 36 px button, pressed when it applies to the caret.
 *
 * @returns the button
 */
function ToolbarActionButton(props: {
  action: ToolbarAction;
  editor: Editor;
  isFocusTarget: boolean;
  onKeyDown: (event: KeyboardEvent<HTMLButtonElement>) => void;
  onFocus: () => void;
}) {
  const { t } = useEditorTranslation();
  const { action, editor } = props;
  const isOn = action.isOn?.(editor);
  const name = isWordButton(action) ? undefined : t(`toolbar.${action.key as IconKey}`);
  const shape =
    name === undefined
      ? 'h-9 shrink-0 px-3 font-body type-meta font-semibold whitespace-nowrap'
      : 'size-10 shrink-0 lg:size-11';
  return (
    <button
      id={`chapter-toolbar-${action.key}`}
      type="button"
      // A word button is named by its words; an icon button by its label, with the shortcut.
      aria-label={name}
      // The name, with its shortcut, as the quick hover label (index.css; Robert, 13 Dec 2026).
      data-hover-label={buttonTitle(t, name, action)}
      // The long footnote label ends at its button, or it makes a phone's page wider than the screen.
      data-hover-label-align={action.key === 'footnote' ? 'end' : undefined}
      aria-keyshortcuts={action.keyshortcuts}
      aria-pressed={action.isOn === undefined ? undefined : isOn}
      tabIndex={props.isFocusTarget ? 0 : -1}
      onClick={() => action.run(editor)}
      onKeyDown={props.onKeyDown}
      onFocus={props.onFocus}
      // Kit .tool: 44 px with the 12 px corner; pressed, the selected fill (Revolver by day).
      className={`inline-flex items-center justify-center rounded-field ${shape} ${
        isOn === true ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading hover:bg-tint'
      } ${action.className ?? ''}`}
    >
      <ButtonFace action={action} />
    </button>
  );
}
