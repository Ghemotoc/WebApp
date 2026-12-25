/**
 * SixDigitCodeInput: the six code boxes of "Type the code" (SOCIAL-2, boards H05c and H05d; kit
 * `.hjcode`, `.hjd`).
 *
 * One real input carries the code, so screen readers hear one field, phones offer the code from
 * the email (autocomplete="one-time-code") and show the number pad (inputmode="numeric"), and a
 * paste of all six digits fills every box (board H05c). The six boxes are drawn under it for
 * sighted people only (aria-hidden): each shows one digit, the next empty one gets the dark edge,
 * and a problem gives all six the danger edge (H05d).
 * Who shows it: LogInCodeStep. What it calls: onChange with the field's text.
 */
import { cn } from '@/lib/utils';

import { logInCodeLength } from '../lib/logInCode';

/** What the boxes need. */
export interface SixDigitCodeInputProps {
  id: string;
  label: string;
  /** The digits so far (0 to 6). */
  value: string;
  onChange: (typed: string) => void;
  /** The id of the problem line under the boxes, when there is one. */
  problemId?: string;
  disabled?: boolean;
}

/** The box classes (kit `.hjd`): 56 px tall, the field corner, a 24 px digit in Inter 600. */
const boxClasses =
  'grid h-14 place-items-center rounded-field border bg-field type-heading font-body font-semibold text-ink';

/**
 * Renders the label, the six boxes and the one input over them.
 *
 * @returns the field
 */
export function SixDigitCodeInput({
  id,
  label,
  value,
  onChange,
  problemId,
  disabled = false,
}: SixDigitCodeInputProps) {
  const hasProblem = problemId !== undefined;
  const boxes = Array.from({ length: logInCodeLength }, (_, index) => value[index] ?? '');
  return (
    <div className="flex flex-col gap-2">
      <label htmlFor={id} className="type-label font-semibold text-ink-heading">
        {label}
      </label>
      {/* The keyboard focus ring sits round the whole row (focus ring for the keyboard only). */}
      <div className="relative rounded-field has-[input:focus-visible]:outline-2 has-[input:focus-visible]:outline-offset-2 has-[input:focus-visible]:outline-focus-ring">
        <div aria-hidden="true" className="grid grid-cols-6 gap-2">
          {boxes.map((digit, index) => (
            <span
              key={index}
              className={cn(
                boxClasses,
                hasProblem && 'border-2 border-destructive',
                !hasProblem && index === value.length && 'border-ink-heading',
                !hasProblem && index !== value.length && 'border-control-border',
              )}
            >
              {digit}
            </span>
          ))}
        </div>
        <input
          id={id}
          type="text"
          inputMode="numeric"
          autoComplete="one-time-code"
          pattern="[0-9]*"
          maxLength={logInCodeLength + 6}
          value={value}
          disabled={disabled}
          aria-invalid={hasProblem ? true : undefined}
          aria-describedby={problemId}
          onChange={(event) => onChange(event.target.value)}
          className="absolute inset-0 h-full w-full cursor-text rounded-field opacity-0"
        />
      </div>
    </div>
  );
}
