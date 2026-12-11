/**
 * JoinStepList: the numbered steps inside a joining page's card (NEWLOOK-12b; board
 * J19-DeleteAccountPublic, kit `.hjsteplist`): each step has its number in a 32 px round in the
 * selected colour, a bold first part and the rest of the sentence in the body colour.
 *
 * The list stays an ordered list, so screen readers still say "1 of 3"; the rounds are drawn
 * beside the words and hidden from them.
 * Who uses it: DeleteAccountPage. What it calls: nothing.
 */

/** One step: its bold first part and, if any, the words after it. */
export interface JoinStep {
  bold: string;
  rest?: string;
}

/** What the list needs. */
export interface JoinStepListProps {
  /** The list's accessible name ("How"). */
  label: string;
  steps: readonly JoinStep[];
}

/**
 * Renders the steps.
 *
 * @param props - see JoinStepListProps
 * @returns the labelled ordered list
 */
export function JoinStepList({ label, steps }: JoinStepListProps) {
  return (
    <ol aria-label={label} className="m-0 grid list-none gap-3 p-0">
      {steps.map((step, index) => (
        <li key={step.bold} className="flex items-start gap-3 type-body text-ink">
          {/* The kit's round: 32 px, the selected colour, the number in Inter 600. */}
          <span
            aria-hidden="true"
            className="inline-flex size-8 shrink-0 items-center justify-center rounded-full bg-chip-on type-label font-semibold text-chip-on-text"
          >
            {index + 1}
          </span>
          <span className="pt-1">
            <b className="font-semibold text-ink-heading">{step.bold}</b>
            {step.rest !== undefined && ` ${step.rest}`}
          </span>
        </li>
      ))}
    </ol>
  );
}
