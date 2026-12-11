/**
 * JoinBand: the lilac joining page with its white card (NEWLOOK-10; boards G01-ClassJoin,
 * G02-ClassInvite and G17-Verify, kit `.cljoin` and `.cljcard`).
 *
 * What it draws: a lilac band the width of the screen that runs down to the footer (the kit's
 * "the lilac of a joining page runs down to the footer"), holding two columns from 1024 px: the
 * page's words at the left (an eyebrow, the big title, a lead line and JoinNotes) and one white
 * card at the right (520 px wide from 1200 px, 400 px from 1024 px), lifted with the dialog
 * shadow. Under 1024 px the card follows the words in one column.
 * Who uses it: JoinClassPage (/class and /class/:code) and VerifyCertificatePage (/verify); the
 * join and log-in pages can take it in NEWLOOK-11.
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
}

/**
 * Renders the band.
 *
 * @param props - see JoinBandProps
 * @returns the lilac band with the words and the card
 */
export function JoinBand({ intro, card, cardLabel, below }: JoinBandProps) {
  return (
    // -mb-24 takes back the footer's 96 px top margin, so the lilac meets the footer.
    <div className="-mb-24 bg-hero">
      <PageContainer className="grid min-h-[600px] grid-cols-1 items-center gap-12 py-12 min-[1024px]:grid-cols-[minmax(0,1fr)_400px] min-[1024px]:gap-16 min-[1024px]:pt-18 min-[1024px]:pb-20 min-[1200px]:grid-cols-[minmax(0,1fr)_520px]">
        <div className="flex min-w-0 flex-col gap-6">{intro}</div>
        <section
          aria-label={cardLabel}
          className="flex min-w-0 flex-col gap-5 rounded-card border border-hero-line bg-paper p-6 shadow-dialog md:p-8"
        >
          {card}
        </section>
      </PageContainer>
      {below !== undefined && <PageContainer className="pb-20">{below}</PageContainer>}
    </div>
  );
}
