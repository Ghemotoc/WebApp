/**
 * BoardCardGrip: the six-dot grip on a chapter card (story S1-E17-19; board E28, NEWLOOK-8b).
 *
 * For the pointer it only shows that the card can be dragged (the whole card is the handle). For
 * the keyboard it is a toggle button named "Pick up Chapter 3: The register": Space picks the card
 * up (pressed), the arrow keys move it and Space puts it down (useBoardPickUp). It points to the
 * line under the board that says so. 24 px wide, it sits in the card's left padding.
 * Who uses it: BoardCard, through BoardCardFace's grip slot. What it calls: ActionIcon and
 * useCardPickUpKeys.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useCardPickUpKeys, type CardMoves } from '../hooks/useBoardPickUp';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the grip needs. */
interface BoardCardGripProps {
  code: string;
  /** "Chapter 3: The register", for the button's name. */
  cardName: string;
  /** The id of the line under the board saying how a card moves. */
  hintId: string;
  moves: CardMoves;
}

/**
 * Renders the grip.
 *
 * @returns the toggle button with the six dots
 */
export function BoardCardGrip({ code, cardName, hintId, moves }: BoardCardGripProps) {
  const { t } = useAtlasTranslation();
  const pickUp = useCardPickUpKeys(code, moves);
  return (
    <button
      id={`atlas-board-grip-${code}`}
      type="button"
      aria-label={t('storyline.board.keyboard.gripName', { name: cardName })}
      aria-pressed={pickUp.isPickedUp}
      aria-describedby={hintId}
      onClick={pickUp.onClick}
      onKeyDown={pickUp.onKeyDown}
      className="absolute top-3 left-0 grid h-8 w-6 cursor-grab place-items-center rounded-field border-0 bg-transparent p-0 text-ink-muted"
    >
      <ActionIcon name="grip" size={16} />
    </button>
  );
}
