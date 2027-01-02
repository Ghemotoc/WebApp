/**
 * joinBandStyles: the class names a joining page's words use (NEWLOOK-10; kit `.cljoin h1` and
 * `.cljoin .lead`), shared by every page drawn on JoinBand.
 *
 * Who uses it: JoinClassPage, ClassInvitePanel, VerifyCertificatePage, SignInPage and
 * JoinHeroWithBubbles (the Join page). What it calls: nothing.
 */

/** The big title at the left: 48 px, then 72 px from 1200 px wide. */
export const joinTitleClasses =
  'm-0 type-display break-words text-ink-heading min-[1200px]:type-display-1';

/** The line under the title: the 18/30 lead, at most 500 px wide. */
export const joinLeadClasses = 'm-0 max-w-[500px] type-lead text-ink';

/**
 * The Join and Log in left column (boards H01d and H05, join layout brief of 12 Dec 2026): a
 * 680 px block from 1360 px that the speech bubbles float in, hidden under 600 px where the card
 * fills the screen (kept for screen readers, so the page keeps its h1). Join's block grows to
 * hold its floating bubbles (at least 470 px, JoinHeroWithBubbles sets it).
 */
export const joinHeroBlockClasses =
  'relative flex min-w-0 flex-col gap-6 max-[599px]:sr-only min-[1360px]:min-h-[420px] min-[1360px]:w-[680px]';

/** Log in's title: 48 px on phones, 72 px from 1024 px, 112 px from 1360 px (kit `.hjl h1`). */
export const joinHeroTitleClasses =
  'm-0 type-display break-words text-ink-heading min-[1024px]:type-display-1 min-[1360px]:type-display-hero';

/**
 * The title of Log in or Join when it holds a long word ("Willkommen", "Trasnocha."), smaller
 * where the word would be wider than the column and cut in two (S1-E20-29).
 */
export const joinHeroLongTitleClasses =
  'm-0 type-display break-words text-ink-heading min-[1100px]:type-display-2 min-[1200px]:type-display-1 min-[1360px]:type-display-hero-m';

/** Join's three-line title, 88 px from 1360 px (canvas V78, kit `.hjl h1.m`). */
export const joinHeroTitleSmallerClasses =
  'm-0 type-display break-words text-ink-heading min-[1024px]:type-display-1 min-[1360px]:type-display-hero-m';

/** Their lead line, 460 px wide at most (kit `.hjl .lead`). */
export const joinHeroLeadClasses = 'm-0 max-w-[460px] type-lead text-ink';
