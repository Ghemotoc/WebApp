/**
 * AddChip: one suggestion that adds itself when pressed, drawn as the board's chip with a plus
 * (NEWLOOK-7a, boards D02 "Suggested genres" and D17 "Suggested for poetry"; kit .chip).
 *
 * The rule (the new look, Rules › Components): a 12 px rounded rectangle 36 px tall with a 44 px
 * touch target, the quiet fill with the 3:1 control edge, Inter 600 13/18, a 14 px plus before
 * the words. It is a plain button, not a toggle: once added, the suggestion leaves the row.
 * Who uses it: GenreSuggestions and TagSuggestions. What it calls: ActionIcon.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';

/** What an AddChip needs. */
export interface AddChipProps {
  /** The words on the chip ("Romance"). */
  label: string;
  /** The fuller name screen readers hear ("Add the genre Romance"); it starts with no other
   * visible words, so it keeps the chip's own words inside it (WCAG 2.5.3). */
  accessibleName: string;
  onAdd: () => void;
}

/**
 * Renders the chip. Its ::after layer stretches the touch target to 44 px without changing how
 * big it looks (DoD: 44 px touch target).
 *
 * @returns the button
 */
export function AddChip({ label, accessibleName, onAdd }: AddChipProps) {
  return (
    <button
      type="button"
      aria-label={accessibleName}
      onClick={onAdd}
      className="button-glass relative inline-flex h-9 max-w-full items-center gap-2 rounded-field border px-4 font-body type-meta leading-none font-semibold whitespace-nowrap after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-['']"
    >
      <ActionIcon name="plus" size={14} />
      <span className="min-w-0 truncate py-1">{label}</span>
    </button>
  );
}
