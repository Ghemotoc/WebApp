/**
 * SeriesMoveButtons: Earlier (↑) and Later (↓) beside a book in a series (story PREMIUM-2a; boards
 * E39 and E40). Each is named for its book ("Earlier: The Lake Under Turda") and is off at its end
 * of the list, since there is nowhere to go.
 * Who uses it: SeriesStoryPicker (Make a series) and SeriesBookRow (the series Atlas). What it
 * calls: nothing; the screen says what a press does.
 */
import { ArrowDownIcon } from '@/components/icons/ArrowDownIcon';
import { Button } from '@/components/ui/Button';

/** What the buttons need. */
interface SeriesMoveButtonsProps {
  /** The accessible names, already filled in with the book's title. */
  earlierLabel: string;
  laterLabel: string;
  isFirst: boolean;
  isLast: boolean;
  onMove: (direction: 'earlier' | 'later') => void;
}

/**
 * Renders the two buttons.
 *
 * @returns Earlier and Later
 */
export function SeriesMoveButtons({
  earlierLabel,
  laterLabel,
  isFirst,
  isLast,
  onMove,
}: SeriesMoveButtonsProps) {
  return (
    <div className="flex shrink-0 gap-1">
      <Button
        variant="secondary"
        className="size-11 px-0"
        aria-label={earlierLabel}
        disabled={isFirst}
        onClick={() => onMove('earlier')}
      >
        <ArrowDownIcon className="rotate-180" aria-hidden="true" />
      </Button>
      <Button
        variant="secondary"
        className="size-11 px-0"
        aria-label={laterLabel}
        disabled={isLast}
        onClick={() => onMove('later')}
      >
        <ArrowDownIcon aria-hidden="true" />
      </Button>
    </div>
  );
}
