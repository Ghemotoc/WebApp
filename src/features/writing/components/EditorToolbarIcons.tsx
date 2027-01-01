/**
 * The icons of the writing page's toolbars, 18 px (story S1-E3-02a, board 4.3; from Phosphor since
 * S1-E16-63). Each is hidden from screen readers; the button carries the name.
 * Who uses it: EditorToolbar and the poem toolbar. What it calls: PhosphorIcon.
 * One is our own drawing: the stanza break, because Phosphor has no icon that means it.
 */
import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { editorDrawings } from '@/components/icons/phosphor/editorDrawings';

/** The size of every toolbar icon, in pixels. */
const toolbarIconSize = 18;

/** A bold "B". */
export function BoldIcon() {
  return <PhosphorIcon drawing={editorDrawings.bold} size={toolbarIconSize} />;
}

/** A slanted "I". */
export function ItalicIcon() {
  return <PhosphorIcon drawing={editorDrawings.italic} size={toolbarIconSize} />;
}

/** An "H" with a small 2. */
export function HeadingIcon() {
  return <PhosphorIcon drawing={editorDrawings.heading} size={toolbarIconSize} />;
}

/** Quotation marks. */
export function QuoteIcon() {
  return <PhosphorIcon drawing={editorDrawings.quote} size={toolbarIconSize} />;
}

/** Three lines with dots. */
export function ListIcon() {
  return <PhosphorIcon drawing={editorDrawings.list} size={toolbarIconSize} />;
}

/** Two chain links. */
export function LinkIcon() {
  return <PhosphorIcon drawing={editorDrawings.link} size={toolbarIconSize} />;
}

/** An "H" without a number: a poem's title (LAYOUTS-4, board D15). */
export function PoemTitleIcon() {
  return <PhosphorIcon drawing={editorDrawings.poemTitle} size={toolbarIconSize} />;
}

/** Lines with an arrow pointing in: indent the line (board D15). */
export function IndentIcon() {
  return <PhosphorIcon drawing={editorDrawings.indent} size={toolbarIconSize} />;
}

/** Lines with an arrow pointing out: outdent the line (board D15). */
export function OutdentIcon() {
  return <PhosphorIcon drawing={editorDrawings.outdent} size={toolbarIconSize} />;
}

/** Lines lined up at the left (board D15). */
export function AlignLeftIcon() {
  return <PhosphorIcon drawing={editorDrawings.alignLeft} size={toolbarIconSize} />;
}

/** Lines in the middle (board D15). */
export function AlignCentreIcon() {
  return <PhosphorIcon drawing={editorDrawings.alignCentre} size={toolbarIconSize} />;
}

/**
 * Two stanzas with a dotted gap between them: a stanza break (board D15). Our own lines on a grid of
 * 24, as thick as Phosphor's bold ones (24 on a grid of 256 is 2.25 here).
 */
export function StanzaIcon() {
  return (
    <svg
      width={toolbarIconSize}
      height={toolbarIconSize}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={2.25}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      <path d="M4 4h16" />
      <path d="M4 8h12" />
      <path d="M6 12h2" />
      <path d="M11 12h2" />
      <path d="M16 12h2" />
      <path d="M4 16h16" />
      <path d="M4 20h12" />
    </svg>
  );
}
