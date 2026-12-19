/**
 * TickButton: the square tick a reader presses beside a material, a tool or a step of a How-to
 * chapter (COOK-3b, board K02), as the recipe reader does beside an ingredient. A toggle button
 * with its pressed state, so a screen reader hears "Got it: try square, toggle button, pressed".
 * Who uses it: HowToLists and HowToSteps. What it calls: CheckIcon.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';

/** What the tick needs. */
export interface TickButtonProps {
  isTicked: boolean;
  /** The button's name, with what it ticks ("Got it: 2 pine battens"). */
  label: string;
  onToggle: () => void;
}

/**
 * Renders the tick.
 *
 * @returns a 24 px toggle button
 */
export function TickButton({ isTicked, label, onToggle }: TickButtonProps) {
  return (
    <button
      type="button"
      aria-pressed={isTicked}
      aria-label={label}
      onClick={onToggle}
      className="flex size-6 shrink-0 items-center justify-center rounded-field border border-control-border bg-surface aria-pressed:border-chip-on aria-pressed:bg-chip-on aria-pressed:text-chip-on-text"
    >
      {isTicked && <CheckIcon size={14} aria-hidden="true" />}
    </button>
  );
}
