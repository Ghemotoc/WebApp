/**
 * StaffPickRibbon: the small ribbon that marks a cover as a staff pick (NEWLOOK-4, boards A04 and
 * B01 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; kit `.rib`).
 *
 * Who shows it: FeaturedBand on the Read page (every featured story is a staff pick). The story
 * page (B01) will use it in NEWLOOK-5a.
 * What it draws: the cover-ribbon shape in src/styles/index.css, inside a cover box that is
 * `relative`. It carries the words "Staff pick" for screen readers, because the colour alone says
 * nothing (WCAG 2.2, 1.4.1); the visible words sit in the block's eyebrow.
 * What it calls: nothing.
 */

/**
 * Renders the ribbon.
 *
 * @param props.label - the words a screen reader reads ("Staff pick")
 * @returns the ribbon span
 */
export function StaffPickRibbon({ label }: { label: string }) {
  return <span className="cover-ribbon" role="img" aria-label={label} />;
}
