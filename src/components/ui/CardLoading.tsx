/**
 * CardLoading: the grey bars that stand where a card or a list will be (story S1-E20-08a, board
 * R6-Cards, "While loading").
 *
 * The place is kept from the first moment, so nothing under it jumps, but the bars show only after
 * 300 ms, because most reads answer sooner (design books item 15). A screen reader hears
 * "Loading…" at that same moment; the bars themselves say nothing to it (WCAG 2.2, 4.1.3).
 * Who uses it: any page that waits for one of the three kinds of card. A whole page that waits
 * uses PagePlaceholder, and a row of covers uses PlaceholderShelf.
 * What it calls: useShowAfter and the "cards" texts.
 */
import { useShowAfter } from '@/lib/loading/useShowAfter';
import { cn } from '@/lib/utils';

import { useCardsTranslation } from './registerCardsTranslations';

/** What the bars stand in for. */
export interface CardLoadingProps {
  /** 'box' and 'tint' draw one card with three bars; 'rows' draws the lines of a list. */
  kind?: 'box' | 'tint' | 'rows';
  /** How many rows to draw for 'rows': about as many as the list will have. */
  rowCount?: number;
}

/** The widths of the bars on the board, so they look like a title and two lines. */
const BAR_WIDTHS = ['w-[55%]', 'w-[90%]', 'w-[70%]'] as const;

/**
 * One card with three bars. The Tint has no edge, like the card it stands in for.
 *
 * @param props.kind - the card it stands in for
 * @returns the card's shape
 */
function CardShape({ kind }: { kind: 'box' | 'tint' }) {
  return (
    <div
      className={cn(
        'flex flex-col gap-3 rounded-card border bg-surface p-6',
        kind === 'box' ? 'border-border' : 'border-transparent',
      )}
    >
      {BAR_WIDTHS.map((width) => (
        <div key={width} className={`h-4 skeleton rounded-cover ${width}`} />
      ))}
    </div>
  );
}

/**
 * The lines of a list, each as tall as a real row.
 *
 * @param props.rowCount - how many rows
 * @returns the rows' shapes
 */
function RowShapes({ rowCount }: { rowCount: number }) {
  return (
    <ul className="m-0 flex list-none flex-col divide-y divide-hairline p-0">
      {Array.from({ length: rowCount }, (_, index) => (
        <li key={index} className="flex min-h-12 items-center">
          <div className={`h-4 skeleton rounded-cover ${BAR_WIDTHS[index % BAR_WIDTHS.length]}`} />
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the waiting place.
 *
 * @param props - see CardLoadingProps
 * @returns the shapes, with the words for a screen reader
 */
export function CardLoading({ kind = 'box', rowCount = 3 }: CardLoadingProps) {
  const { t } = useCardsTranslation();
  const isShown = useShowAfter();
  return (
    <div className="min-w-0">
      {/* The status line stands on the page from the start, empty: a screen reader only says words
          that arrive in a line it already knows. */}
      <p role="status" className="sr-only">
        {isShown ? t('loading') : ''}
      </p>
      {/* `invisible` keeps the place during the first 300 ms. */}
      <div aria-hidden="true" className={isShown ? undefined : 'invisible'}>
        {kind === 'rows' ? <RowShapes rowCount={rowCount} /> : <CardShape kind={kind} />}
      </div>
    </div>
  );
}
