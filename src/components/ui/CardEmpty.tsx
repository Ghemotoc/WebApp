/**
 * CardEmpty: what stands where a card or a list would be when there is nothing in it yet (story
 * S1-E20-08a, board R6-Cards, "Empty").
 *
 * The rule from S1-E20-02: one sentence and one thing to do, and no apology. The type asks for
 * both, so an empty place always leads on. It looks the same for all three kinds of card.
 * Who uses it: any page with one of the three kinds of card. The older EmptyState leaves the pages
 * as they move (S1-E20-08b). What it calls: BoxCard.
 */
import type { ReactNode } from 'react';

import { BoxCard } from './BoxCard';

/** What the empty place needs. */
export interface CardEmptyProps {
  /** The name of what will stand here ("Bookshelves"). */
  title: string;
  /** One sentence: what it is for. */
  sentence: ReactNode;
  /** The one thing to do: a quiet button, or a link drawn as one. */
  action: ReactNode;
  /** The title's place in the page's outline: 2 (the default) or 3. */
  headingLevel?: 2 | 3;
}

/**
 * Renders the empty place.
 *
 * @param props - see CardEmptyProps
 * @returns the box
 */
export function CardEmpty({ title, sentence, action, headingLevel }: CardEmptyProps) {
  return (
    <BoxCard title={title} headingLevel={headingLevel} action={action}>
      <p className="m-0 type-body text-ink">{sentence}</p>
    </BoxCard>
  );
}
