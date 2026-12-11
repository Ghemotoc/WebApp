/**
 * FinishStep: one numbered part of the Finish account card (DOB-1b, board H17): the number in a
 * round mark (Revolver by day, violet #7F319A at night: the selected-control colour), or a green
 * tick once the part is done, with the part's content beside it.
 *
 * Who uses it: FinishAccountPage, for "Confirm the email" and "Date of birth".
 */
import type { ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';

/** What one part shows. */
interface FinishStepProps {
  /** The part's number, 1 or 2. */
  number: number;
  /** True once the part is done: the mark becomes a green tick. */
  isDone: boolean;
  /** The words a screen reader hears for the tick ("Done"). */
  doneLabel: string;
  children: ReactNode;
}

/**
 * Renders the part as a list item.
 *
 * @returns the numbered row
 */
export function FinishStep({ number, isDone, doneLabel, children }: FinishStepProps) {
  return (
    <li className="grid grid-cols-[32px_minmax(0,1fr)] gap-4">
      {isDone ? (
        <span className="flex size-8 items-center justify-center rounded-full bg-(--success-bg) text-(--success-text)">
          <ActionIcon name="check" size={18} />
          <span className="sr-only">{doneLabel}</span>
        </span>
      ) : (
        <span
          aria-hidden="true"
          className="flex size-8 items-center justify-center rounded-full bg-chip-on type-label font-semibold text-chip-on-text"
        >
          {number}
        </span>
      )}
      <div className="flex min-w-0 flex-col gap-2">{children}</div>
    </li>
  );
}
