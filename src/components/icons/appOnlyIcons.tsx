/**
 * Line icons that only the apps draw (S1-E16-33).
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
} as const;
