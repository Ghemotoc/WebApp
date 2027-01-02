/**
 * FactRow: one label and its value in the box of facts on the story page (S1-E20-13, board
 * R8-StoryPage; approved by Robert, 31 Dec 2026): "Rating" at the left, "Young Adult" at the right
 * and a fine line under them. It stands inside a <dl>, so a screen reader reads the two together.
 *
 * Who uses it: StoryLabels, EditionFactRows and ClassicCredit. What it calls: nothing.
 */
import type { ReactNode } from 'react';

/**
 * Renders the pair.
 *
 * @param props.label - the name of the fact, already translated
 * @param props.children - the value: words or a link
 * @returns the row
 */
export function FactRow({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div className="flex min-w-0 items-baseline justify-between gap-4 border-b border-border py-2 last:border-b-0">
      <dt className="min-w-0 type-meta break-words text-ink-muted">{label}</dt>
      <dd className="m-0 min-w-0 text-right font-semibold wrap-anywhere text-ink">{children}</dd>
    </div>
  );
}
