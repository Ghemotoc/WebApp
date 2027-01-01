/**
 * Icons that only the apps draw (S1-E16-33, S1-E16-43, S1-E16-51).
 *
 * Why a file of its own: whatever stands in ActionIcon.tsx travels with the website's pages, and the
 * chapter reader has a script budget (e2e/reader-performance.spec.ts). No page imports this file, so
 * these drawings never reach a browser. An icon here wins over the website's icon with the same name.
 * Two kinds of drawing: our lines on a 24 px grid, 1.8 px wide, or Phosphor's own filled shapes
 * (S1-E16-63). For Phosphor's, copy the file to ./phosphor/, write `// Phosphor: house` on the line
 * above the icon and copy the file's paths unchanged. npm run apps:theme stops if they differ.
 * Who reads it: scripts/contracts/app-icons.ts, for `npm run apps:theme`.
 */
export const drawings = {
  // A list that stands beside the page on a tablet: its button opens and closes it (boards D01 and D05).
  sideList: (
    <>
      <path d="M4 6h16" />
      <path d="M4 12h10" />
      <path d="M4 18h10" />
      <path d="M20 9l-3 3 3 3" />
    </>
  ),
  // The format bar of a poem (board D15); the website's own are in EditorToolbarIcons.tsx.
  indentLine: (
    <>
      <path d="M10 6h10" />
      <path d="M10 12h10" />
      <path d="M10 18h10" />
      <path d="M4 9l3 3-3 3" />
    </>
  ),
  outdentLine: (
    <>
      <path d="M10 6h10" />
      <path d="M10 12h10" />
      <path d="M10 18h10" />
      <path d="M7 9l-3 3 3 3" />
    </>
  ),
  centerLines: (
    <>
      <path d="M4 6h16" />
      <path d="M7 10h10" />
      <path d="M4 14h16" />
      <path d="M7 18h10" />
    </>
  ),
  // The open place in a phone's tabs and a tablet's menu (S1-E16-51, Robert, 1 Jan 2027): the same
  // shapes as the line icons, filled. The line on the book stays open, so it still reads as a book.
  homeFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <path d="M4 11 12 4l8 7h-2v9H6v-9z" />
      </g>
      <path d="M4 11 12 4l8 7" />
      <path d="M6 10v10h12V10" />
    </>
  ),
  libraryFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <path d="M4 21V5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM8 6.2v1.6h7V6.2z" />
      </g>
      <path d="M4 19.5V5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2" />
    </>
  ),
  writeFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z" />
      </g>
      <path d="M12 20h9" />
      <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z" />
    </>
  ),
  personFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <circle cx="12" cy="8" r="4" />
        <path d="M4 21a8 8 0 0 1 16 0z" />
      </g>
      <circle cx="12" cy="8" r="4" />
      <path d="M4 21a8 8 0 0 1 16 0z" />
    </>
  ),
  messagesFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <path d="M14 9a2 2 0 0 1-2 2H6l-3 3V4a2 2 0 0 1 2-2h7a2 2 0 0 1 2 2z" />
      </g>
      <path d="M14 9a2 2 0 0 1-2 2H6l-3 3V4a2 2 0 0 1 2-2h7a2 2 0 0 1 2 2z" />
      <path d="M18 9h1a2 2 0 0 1 2 2v10l-3-3h-6a2 2 0 0 1-2-2v-1" />
    </>
  ),
  peopleFilled: (
    <>
      <g fill="currentColor" stroke="none">
        <circle cx="9" cy="8" r="3.5" />
        <path d="M2.5 20a6.5 6.5 0 0 1 13 0z" />
      </g>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20a6.5 6.5 0 0 1 13 0z" />
      <path d="M16 4.6a3.5 3.5 0 0 1 0 6.8" />
      <path d="M18 14a6.5 6.5 0 0 1 3.5 6" />
    </>
  ),
  // A visitor's row "Log in" at the foot of a tablet's menu (S1-E16-53).
  logIn: (
    <>
      <path d="M14 4h5v16h-5" />
      <path d="M10 8l4 4-4 4" />
      <path d="M14 12H5" />
    </>
  ),
  // "Log out" at the foot of a tablet's menu (S1-E16-53).
  logOut: (
    <>
      <path d="M10 4H5v16h5" />
      <path d="M15 8l4 4-4 4" />
      <path d="M19 12H10" />
    </>
  ),
} as const;
