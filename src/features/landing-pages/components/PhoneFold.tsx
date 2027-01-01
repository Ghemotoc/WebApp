/**
 * PhoneFold: one row of a landing page that opens and closes on a phone (S1-E20-22; Sasha's notes,
 * 1 Jan 2027: "the whole row opens it").
 *
 * It is a native details and summary pair, so a tap, Enter or Space opens it, screen readers
 * announce it as expanded or collapsed, and folded words stay in the page for search engines.
 * Who shows it: IconCardsBlock and FactsTableBlock, under 600 px only; wider screens draw the same
 * words as plain cards and rows. What it calls: ChevronDownIcon.
 */
import type { ReactNode } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { cn } from '@/lib/utils';

/** What a row needs. */
interface PhoneFoldProps {
  /** The row's words, always on screen. */
  summary: ReactNode;
  /** Whether it starts open. */
  isOpenAtFirst: boolean;
  /** The box around the row: its tint and corners, or the line under it. */
  className?: string;
  /** What opening it shows. */
  children: ReactNode;
}

/**
 * Renders the row.
 *
 * @returns the details element
 */
export function PhoneFold({ summary, isOpenAtFirst, className, children }: PhoneFoldProps) {
  return (
    <details open={isOpenAtFirst} className={cn('group', className)}>
      <summary className="flex min-h-14 cursor-pointer list-none items-center gap-3 py-2 [&::-webkit-details-marker]:hidden">
        {summary}
        <span className="ml-auto inline-flex shrink-0 text-ink-heading group-open:rotate-180">
          <ChevronDownIcon />
        </span>
      </summary>
      <div className="pb-4">{children}</div>
    </details>
  );
}
