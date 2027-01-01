/**
 * PaperCard: the story paper card of the public pages: a raspberry bookmark at the top right and a
 * large pale mark behind the words (the home page's passage card, as the drawings Robert approved on
 * 31 Dec 2026 use it for a name and for a writing prompt).
 *
 * Who shows it: NameCard (S1-E3-28) and the cards with a prompt (S1-E11-129). What it calls: nothing.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** What the card needs. */
interface PaperCardProps {
  /** What the card is, for screen readers ("Write about this"). */
  label: string;
  /**
   * The sign drawn large and pale behind the words: a name's first letter, or a quotation mark; null
   * while the card asks a question, so that nothing stands behind its small words.
   */
  mark: string | null;
  /** The card's place in the page. */
  className?: string;
  children: ReactNode;
}

/**
 * Renders the card.
 *
 * @returns the labelled section with its decoration
 */
export function PaperCard({ label, mark, className, children }: PaperCardProps) {
  return (
    <section
      aria-label={label}
      className={cn(
        'relative min-w-0 overflow-hidden rounded-card bg-story-paper px-5 pt-6 pb-4 sm:p-8',
        className,
      )}
    >
      {/* The bookmark, as on the home page's card. It and the mark are raspberry, as drawn: a link's
          color would turn dark inside a tinted box. */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-5 h-[43px] w-4 bg-plum-to [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)] sm:right-8"
      />
      {/* The pale mark is a picture, so screen readers skip it. It has no type step: 200 px on a
          phone and 260 px in wider windows, like the quotation mark on the home page's card. */}
      {mark !== null && (
        <span
          aria-hidden="true"
          data-look-exempt
          style={{ fontSize: 'var(--letter-size)' }}
          className="pointer-events-none absolute -top-6 left-3 [--letter-size:200px] font-story leading-none font-semibold text-plum-to opacity-15 in-data-[theme=night]:opacity-40 select-none sm:-top-8 sm:left-5 sm:[--letter-size:260px]"
        >
          {mark}
        </span>
      )}
      {children}
    </section>
  );
}
