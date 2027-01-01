/**
 * TintCardRow: up to three Tint cards side by side (story S1-E20-08a, board R6-Cards: "three in a
 * row at most, each a different tint").
 *
 * The row gives the colors itself, in the order sky, yellow, pink, and its type refuses a fourth
 * card, so a page can't break either rule. The cards stand side by side from 768 px and under each
 * other on a phone.
 * Who uses it: Together's three ways to start (S1-E20-03) comes first. What it calls: TintCard.
 */
import { cn } from '@/lib/utils';

import { TintCard, type CardTint, type TintCardContent } from './TintCard';

/** One card of the row, with a name that stays the same when its words change. */
export interface TintCardRowItem extends TintCardContent {
  id: string;
}

/** What the row needs: one, two or three cards. */
export interface TintCardRowProps {
  cards:
    | readonly [TintCardRowItem]
    | readonly [TintCardRowItem, TintCardRowItem]
    | readonly [TintCardRowItem, TintCardRowItem, TintCardRowItem];
  /** The titles' place in the page's outline: 2, or 3 (the default) under a section's own h2. */
  headingLevel?: 2 | 3;
}

/** The colors in the order the board draws them. */
const TINT_ORDER: readonly CardTint[] = ['sky', 'yellow', 'pink'];

/** The columns from 768 px, one for each card. */
const COLUMN_CLASSES = { 1: '', 2: 'md:grid-cols-2', 3: 'md:grid-cols-3' } as const;

/**
 * Renders the row as a list, so a screen reader says how many invitations there are.
 *
 * @param props - see TintCardRowProps
 * @returns the list
 */
export function TintCardRow({ cards, headingLevel = 3 }: TintCardRowProps) {
  return (
    <ul
      className={cn(
        'm-0 grid list-none grid-cols-1 gap-4 p-0 lg:gap-6',
        COLUMN_CLASSES[cards.length],
      )}
    >
      {cards.map(({ id, ...words }, index) => (
        <li key={id} className="flex min-w-0">
          <TintCard
            {...words}
            tint={TINT_ORDER[index] ?? 'sky'}
            headingLevel={headingLevel}
            className="w-full"
          />
        </li>
      ))}
    </ul>
  );
}
