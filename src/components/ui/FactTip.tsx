/**
 * FactTip: a short fact with a 24 px "i" after it whose tip holds the explanation (NEWLOOK canvas
 * Version 41, "use the i when possible to save space", Robert, 10 Dec 2026, 10:35 UTC; kit
 * `withTip()`). The fact stays on the page; the tip is never the only copy of something a member
 * needs to finish a task (DoD, tooltip pattern; WCAG 2.2, 1.4.13).
 *
 * Who uses it: the search filters (A05, A08), the Library and Add to a bookshelf (C01, C03), the
 * writing dashboard (D01) and the Chapters page (D03). What it calls: InfoTooltip with isFact.
 */
import { useId } from 'react';

import { InfoTooltip } from './InfoTooltip';

/** What the fact needs. */
export interface FactTipProps {
  /** The short fact shown on the page, for example "Totals only". */
  fact: string;
  /** The explanation in the tip. */
  text: string;
  /** The "i" button's name, for example "About totals only"; the button points at the tip. */
  buttonLabel: string;
  /** Extra classes for the line, such as a colour on a coloured card. */
  className?: string;
  /** The tip's id when a control nearby points at it with aria-describedby; made here otherwise. */
  tooltipId?: string;
}

/**
 * Renders the fact in the meta style, then the "i" with its tip.
 *
 * @returns one meta line
 */
export function FactTip({ fact, text, buttonLabel, className, tooltipId }: FactTipProps) {
  // Each tip needs its own id so the button can point at it.
  const ownId = useId();
  const tipId = tooltipId ?? ownId;
  return (
    <p className={`m-0 flex max-w-none items-center type-meta ${className ?? ''}`}>
      <span>{fact}</span>
      <InfoTooltip tooltipId={tipId} buttonLabel={buttonLabel} text={text} isFact />
    </p>
  );
}
