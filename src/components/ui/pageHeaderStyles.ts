/**
 * The look of a link that stands on a line of its own under a page's title ("How ranking works",
 * "How classics are chosen and checked"; S1-E20-01, board R1-PageHeaders): Inter 600 in the link
 * colour, underlined, at least 24 px tall for a finger (WCAG 2.2, 2.5.8).
 *
 * Who uses it: the links inside PageHeader. It sits in its own file so PageHeader.tsx exports only
 * a component, which fast refresh needs (like buttonStyles.ts).
 */
export const headerLinkClassName =
  'inline-flex min-h-6 items-center type-label font-semibold text-link underline underline-offset-[3px]';
