/**
 * TintCard: the Tint, the second of the three kinds of card (story S1-E20-08a, design review of
 * 31 Dec 2026, system 6, board R6-Cards; approved by Robert, 31 Dec 2026).
 *
 * A Tint invites the reader to do one thing: say hello, read a guide. It has a soft color and no
 * edge, and holds a title, at most one line of facts, one line of text and one quiet button. At
 * night every tint is the same dark gray (the card colors in src/styles/tokens.css), so the color
 * never carries a meaning.
 * Who uses it: TintCardRow, which puts up to three side by side; a page may also show one alone.
 * What it calls: nothing; plain markup.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** The four soft colors a Tint can have. */
export type CardTint = 'sky' | 'yellow' | 'pink' | 'lilac';

/** The words of one invitation. */
export interface TintCardContent {
  /** A small picture above the title, for the eye only: the title and line say the same in words. */
  picture?: ReactNode;
  /** The title: what the reader can do. */
  title: ReactNode;
  /** One line of short facts under the title ("Guide · 2 min"). */
  fact?: ReactNode;
  /** One line that says what happens. */
  line: ReactNode;
  /** One quiet button, or a link drawn as one: `buttonClassName({ variant: 'secondary' })`. */
  action: ReactNode;
}

/** What one Tint needs. */
export interface TintCardProps extends TintCardContent {
  tint: CardTint;
  /** The title's place in the page's outline: 2, or 3 (the default) under a section's own h2. */
  headingLevel?: 2 | 3;
  /** Classes for the card's place on the page. Never a color, corner or padding. */
  className?: string;
}

/** Each tint's class, written out in full so Tailwind finds it. */
const TINT_CLASSES: Record<CardTint, string> = {
  sky: 'bg-card-sky',
  yellow: 'bg-card-yellow',
  pink: 'bg-card-pink',
  lilac: 'bg-card-lilac',
};

/**
 * Renders the card. The button keeps to the bottom, so the buttons of a row stand in one line when
 * a title wraps in one language and not in another.
 *
 * @param props - see TintCardProps
 * @returns the card
 */
export function TintCard({
  tint,
  picture,
  title,
  fact,
  line,
  action,
  headingLevel = 3,
  className,
}: TintCardProps) {
  const Heading = headingLevel === 2 ? 'h2' : 'h3';
  return (
    <div
      className={cn(
        'flex min-w-0 flex-col items-start gap-2 rounded-card p-6 text-on-card',
        TINT_CLASSES[tint],
        className,
      )}
    >
      {picture !== undefined && (
        <div aria-hidden="true" className="max-w-full pb-2">
          {picture}
        </div>
      )}
      <Heading className="m-0 max-w-full type-card-title wrap-anywhere text-on-card">
        {title}
      </Heading>
      {fact !== undefined && <p className="m-0 type-meta text-on-card">{fact}</p>}
      <p className="m-0 type-body text-on-card">{line}</p>
      <div className="mt-auto flex max-w-full pt-2">{action}</div>
    </div>
  );
}
