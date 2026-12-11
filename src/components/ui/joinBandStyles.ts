/**
 * joinBandStyles: the class names a joining page's words use (NEWLOOK-10; kit `.cljoin h1` and
 * `.cljoin .lead`), shared by every page drawn on JoinBand.
 *
 * Who uses it: JoinClassPage, ClassInvitePanel and VerifyCertificatePage. What it calls: nothing.
 */

/** The big title at the left: 48 px, then 72 px from 1200 px wide. */
export const joinTitleClasses =
  'm-0 type-display break-words text-ink-heading min-[1200px]:type-display-1';

/** The line under the title: the 18/30 lead, at most 500 px wide. */
export const joinLeadClasses = 'm-0 max-w-[500px] type-lead text-ink';
