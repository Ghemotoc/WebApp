/**
 * The chevrons and the drag mark on a story's Chapters page, drawn as inline SVG from board D03
 * of the website new look (NEWLOOK-7a; story S1-E3-04, user story 5.3). Plain line icons, not
 * doodles. Each is hidden from screen readers; the button around it carries the name. The plus and the "…" come from ActionIcon.
 * Who uses it: ChapterRowActions (the chevrons) and ManagedChapterRow (the drag mark).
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
      focusable="false"
      {...props}
    />
  );
}

/** A chevron pointing up: "Move chapter 3 earlier" (board D03). */
export function ArrowEarlierIcon() {
  return (
    <Frame>
      <path d="m6 15 6-6 6 6" />
    </Frame>
  );
}

/** A chevron pointing down: "Move chapter 3 later" (board D03). */
export function ArrowLaterIcon() {
  return (
    <Frame>
      <path d="m6 9 6 6 6-6" />
    </Frame>
  );
}

/** The drag mark at the start of a row: one short line (board D03). The row is what drags. */
export function DragLineIcon() {
  return (
    <Frame>
      <path d="M4 12h16" />
    </Frame>
  );
}
