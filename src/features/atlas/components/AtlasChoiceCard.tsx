/**
 * AtlasChoiceCard: one choice of a short radio group drawn as a bordered card (the kit's .pick4
 * .pk, boards E41 and E43, NEWLOOK-8b): its name, its line beside it, and a tick box at the right.
 * The picked card gets the 2 px Revolver edge, the lilac fill and a filled tick, like the new
 * story's category cards. The card is the label of a real radio button kept out of sight, so the
 * group reads and works as radio buttons; the card shows the keyboard focus ring.
 * Who uses it: SeriesJoinPairCard ("What to do") and AtlasDownloadScope ("What").
 * What it calls: CheckIcon.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';

/** What one card needs. */
export interface AtlasChoiceCardProps {
  id: string;
  /** The radio group's name. */
  name: string;
  label: string;
  /** The line beside the label, read as its description. */
  note: string;
  isChosen: boolean;
  onChoose: () => void;
}

/**
 * Renders one card.
 *
 * @returns the label holding the hidden radio button, the words and the tick
 */
export function AtlasChoiceCard({
  id,
  name,
  label,
  note,
  isChosen,
  onChoose,
}: AtlasChoiceCardProps) {
  return (
    <label
      htmlFor={id}
      className={cn(
        'flex min-w-0 cursor-pointer items-center gap-4 rounded-card px-4 py-4 text-ink-heading has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring) has-[:focus-visible]:outline-solid',
        isChosen ? 'border-2 border-chip-on bg-hero' : 'border border-control-border bg-page',
      )}
    >
      {/* The real radio button, out of sight: the card is its label, the tick its picture. */}
      <input
        id={id}
        type="radio"
        name={name}
        className="sr-only"
        checked={isChosen}
        onChange={onChoose}
        aria-labelledby={`${id}-label`}
        aria-describedby={`${id}-note`}
      />
      <span className="flex min-w-0 flex-1 flex-wrap items-baseline gap-x-4 gap-y-1">
        <span id={`${id}-label`} className="type-long font-semibold">
          {label}
        </span>
        <span id={`${id}-note`} className="type-meta text-ink-muted">
          {note}
        </span>
      </span>
      <span
        aria-hidden="true"
        className={cn(
          'grid size-6 shrink-0 place-items-center rounded-cover border',
          isChosen
            ? 'border-chip-on bg-chip-on text-chip-on-text'
            : 'border-control-border text-transparent',
        )}
      >
        <CheckIcon size={14} />
      </span>
    </label>
  );
}
