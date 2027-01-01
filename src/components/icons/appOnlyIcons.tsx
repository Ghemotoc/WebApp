/**
 * Line icons that only the apps draw (S1-E16-33, S1-E16-43).
 *
 * Why a file of its own: whatever stands in ActionIcon.tsx travels with the website's pages, and the
 * chapter reader has a script budget (e2e/reader-performance.spec.ts). No page imports this file, so
 * these drawings never reach a browser. Same drawing rules as ActionIcon: a 24 px grid and a 1.8 px
 * stroke.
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
