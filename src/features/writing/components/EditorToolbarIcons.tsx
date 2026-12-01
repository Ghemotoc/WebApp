/**
 * The toolbar's icons, drawn as inline SVG from board 4.3 (story S1-E3-02a): 18 px line icons,
 * like the rest of the app's icons. Each is hidden from screen readers; the button carries the name.
 * Who uses it: EditorToolbar.
 */
import type { SVGProps } from 'react';

/** The shared frame: 18 px, stroked in the current colour. */
function Frame(props: SVGProps<SVGSVGElement>) {
  return (
    <svg
      width="18"
      height="18"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      {...props}
    />
  );
}

/** A bold "B". */
export function BoldIcon() {
  return (
    <Frame>
      <path d="M6 12h9a4 4 0 0 1 0 8H7a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1h7a4 4 0 0 1 0 8" />
    </Frame>
  );
}

/** A slanted "I". */
export function ItalicIcon() {
  return (
    <Frame strokeWidth="1.9">
      <line x1="19" x2="10" y1="4" y2="4" />
      <line x1="14" x2="5" y1="20" y2="20" />
      <line x1="15" x2="9" y1="4" y2="20" />
    </Frame>
  );
}

/** An "H" with a small 2. */
export function HeadingIcon() {
  return (
    <Frame>
      <path d="M4 12h8" />
      <path d="M4 18V6" />
      <path d="M12 18V6" />
      <path d="M17 10a2 2 0 0 1 4 0c0 1.5-2 2.5-4 5h4" />
    </Frame>
  );
}

/** Quotation marks. */
export function QuoteIcon() {
  return (
    <Frame>
      <path d="M16 3a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2 1 1 0 0 1 1 1v1a2 2 0 0 1-2 2 1 1 0 0 0-1 1v2a1 1 0 0 0 1 1 6 6 0 0 0 6-6V5a2 2 0 0 0-2-2z" />
      <path d="M5 3a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2 1 1 0 0 1 1 1v1a2 2 0 0 1-2 2 1 1 0 0 0-1 1v2a1 1 0 0 0 1 1 6 6 0 0 0 6-6V5a2 2 0 0 0-2-2z" />
    </Frame>
  );
}

/** Three lines with dots. */
export function ListIcon() {
  return (
    <Frame>
      <line x1="8" x2="21" y1="6" y2="6" />
      <line x1="8" x2="21" y1="12" y2="12" />
      <line x1="8" x2="21" y1="18" y2="18" />
      <line x1="3" x2="3.01" y1="6" y2="6" />
      <line x1="3" x2="3.01" y1="12" y2="12" />
      <line x1="3" x2="3.01" y1="18" y2="18" />
    </Frame>
  );
}

/** Two chain links. */
export function LinkIcon() {
  return (
    <Frame>
      <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71" />
      <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71" />
    </Frame>
  );
}

/** An "H" without a number: a poem's title (LAYOUTS-4, board D15). */
export function PoemTitleIcon() {
  return (
    <Frame>
      <path d="M6 12h12" />
      <path d="M6 19V5" />
      <path d="M18 19V5" />
    </Frame>
  );
}

/** Three lines with an arrow pointing in: indent the line (board D15). */
export function IndentIcon() {
  return (
    <Frame>
      <path d="M10 6h10" />
      <path d="M10 12h10" />
      <path d="M10 18h10" />
      <path d="m4 9 3 3-3 3" />
    </Frame>
  );
}

/** Three lines with an arrow pointing out: outdent the line (board D15). */
export function OutdentIcon() {
  return (
    <Frame>
      <path d="M10 6h10" />
      <path d="M10 12h10" />
      <path d="M10 18h10" />
      <path d="m7 9-3 3 3 3" />
    </Frame>
  );
}

/** Two stanzas with a dotted gap between them: a stanza break (board D15). */
export function StanzaIcon() {
  return (
    <Frame>
      <path d="M4 4h16" />
      <path d="M4 8h12" />
      <path d="M6 12h2" />
      <path d="M11 12h2" />
      <path d="M16 12h2" />
      <path d="M4 16h16" />
      <path d="M4 20h12" />
    </Frame>
  );
}

/** Lines lined up at the left (board D15). */
export function AlignLeftIcon() {
  return (
    <Frame>
      <path d="M4 6h16" />
      <path d="M4 10h10" />
      <path d="M4 14h16" />
      <path d="M4 18h10" />
    </Frame>
  );
}

/** Lines in the middle (board D15). */
export function AlignCentreIcon() {
  return (
    <Frame>
      <path d="M4 6h16" />
      <path d="M7 10h10" />
      <path d="M4 14h16" />
      <path d="M7 18h10" />
    </Frame>
  );
}
