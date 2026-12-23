/**
 * JoinBand: the lilac joining page with its white card (NEWLOOK-10; boards G01-ClassJoin,
 * G02-ClassInvite and G17-Verify, kit `.cljoin` and `.cljcard`).
 *
 * What it draws: a lilac band the width of the screen that runs down to the footer (the kit's
 * "the lilac of a joining page runs down to the footer"), holding two columns from 1024 px: the
 * page's words at the left (an eyebrow, the big title, a lead line and JoinNotes) and one white
 * card at the right (520 px wide from 1200 px, 400 px from 1024 px), lifted with the dialog
 * shadow. Under 1024 px the card follows the words in one column.
 * Who uses it: JoinClassPage (/class and /class/:code) and VerifyCertificatePage (/verify), and
 * the Join and Log in pages with `isCentred` (boards H01d and H05; join layout brief, Robert,
 * 12 Dec 2026, 07:34 UTC): from 1024 px the words and a 480 px card sit together in the middle,
 * 64 px apart (`minmax(0, auto) 480px`, centred), instead of the card at the far right.
 * What it calls: PageContainer.
 */
import type { ReactNode } from 'react';

import { PageContainer } from './PageContainer';

/** What JoinBand takes. */
export interface JoinBandProps {
  /** The left column: the page's title and what goes with it. */
  intro: ReactNode;
  /** The card's contents, starting with its own heading. */
  card: ReactNode;
  /** The card's accessible name (the board names each card, such as "Find the class"). */
  cardLabel: string;
  /** Anything that follows the two columns on the lilac (the closing page's data download). */
  below?: ReactNode;
  /** The Join and Log in layout: words and a 480 px card together in the middle (H01d, H05). */
  isCentred?: boolean;
}

/** The usual band: words at the left, the card at the right edge (400 px, 520 px from 1200 px). */
const spreadGridClasses =
  'grid min-h-[600px] grid-cols-1 items-center gap-12 py-12 min-[1024px]:grid-cols-[minmax(0,1fr)_400px] min-[1024px]:gap-16 min-[1024px]:pt-18 min-[1024px]:pb-20 min-[1200px]:grid-cols-[minmax(0,1fr)_520px]';

/**
 * Join and Log in (brief: padding 56 px 64 px 96 px, gap 64 px, both columns at the top). Under
 * 600 px, where the words are hidden, the card starts 24 px below the header (Robert, 22 Dec 2026).
 */
const centredGridClasses =
  'grid grid-cols-1 items-start gap-12 py-12 max-[599px]:gap-6 max-[599px]:py-6 min-[1024px]:grid-cols-[minmax(0,auto)_480px] min-[1024px]:justify-center min-[1024px]:gap-16 min-[1024px]:pt-14 min-[1024px]:pb-24';

/** The words' column. */
const spreadIntroClasses = 'flex min-w-0 flex-col gap-6';

/**
 * The Join and Log in words' column. Under 600 px it draws no box of its own, so words kept only
 * for screen readers leave no empty row and gap above the card.
 */
const centredIntroClasses = `${spreadIntroClasses} max-[599px]:contents`;

/** The usual card: the hero line, 20 px between its parts. */
const spreadCardClasses =
  'flex min-w-0 flex-col gap-5 rounded-card border border-hero-line bg-paper p-6 shadow-dialog md:p-8';

/** The Join and Log in card: 16 px between its parts, 32 px padding, no line (brief). */
const centredCardClasses =
  'flex min-w-0 flex-col gap-4 rounded-card bg-paper p-6 shadow-dialog md:p-8';

/**
 * Renders the band.
 *
 * @param props - see JoinBandProps
 * @returns the lilac band with the words and the card
 */
export function JoinBand({ intro, card, cardLabel, below, isCentred = false }: JoinBandProps) {
  return (
    // -mb-24 takes back the footer's 96 px top margin, so the lilac meets the footer.
    <div className="-mb-24 bg-hero">
      <PageContainer className={isCentred ? centredGridClasses : spreadGridClasses}>
        <div className={isCentred ? centredIntroClasses : spreadIntroClasses}>{intro}</div>
        <section
          aria-label={cardLabel}
          className={isCentred ? centredCardClasses : spreadCardClasses}
        >
          {card}
        </section>
      </PageContainer>
      {below !== undefined && <PageContainer className="pb-20">{below}</PageContainer>}
    </div>
  );
}
