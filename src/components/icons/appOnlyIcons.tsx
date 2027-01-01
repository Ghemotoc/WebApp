/**
 * Our own line drawings that only the apps show (S1-E16-33, S1-E16-43, S1-E16-51).
 *
 * Why they aren't Phosphor's: these three belong to the format bar of a poem, and Phosphor has none
 * that means the same. The icons from Phosphor that only the apps show are in
 * ./phosphor/app-only-icons.json. No page imports this file, so its drawings never reach a browser.
 * How they are drawn: lines on a 24 px grid, 1.8 px wide.
 * Who reads it: scripts/contracts/app-icons.ts, for `npm run apps:theme`.
 */
export const drawings = {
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
} as const;
