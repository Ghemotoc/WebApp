/**
 * useBoardPickUp: moving a chapter card on the chapter board with the keyboard (story S1-E17-19;
 * board E28: "With a keyboard, Space picks a card up, the arrow keys move it and Space puts it
 * down"; NEWLOOK-8b).
 *
 * ChapterBoard holds which card is picked up (one at a time) and shares it through
 * BoardPickUpContext; each card's grip is a button (BoardCardGrip) that asks useCardPickUpKeys for
 * its handlers. Space (or Enter) on the grip picks the card up; while it is picked up, the arrow
 * keys make the same four moves as its "…" menu: Up is Earlier, Down is Later, Left is Previous
 * act and Right is Next act; Space, Enter or Escape put it down.
 * Who uses it: ChapterBoard (the context) and BoardCardGrip (the keys). What it calls: nothing.
 */
import { createContext, useContext, type KeyboardEvent, type MouseEvent } from 'react';

/** Which card is picked up, and how to change it. */
export interface BoardPickUp {
  /** The picked-up card's chapter code, or null. */
  pickedCode: string | null;
  setPickedCode: (code: string | null) => void;
}

/** Shared by the board with its cards; without a board around it nothing can be picked up. */
export const BoardPickUpContext = createContext<BoardPickUp>({
  pickedCode: null,
  setPickedCode: () => undefined,
});

/** The four moves a picked-up card can make, as its menu has them (null where it can't). */
export interface CardMoves {
  onEarlier: (() => void) | null;
  onLater: (() => void) | null;
  onPreviousAct: (() => void) | null;
  onNextAct: (() => void) | null;
}

/**
 * The move an arrow key makes.
 *
 * @param key - the key's name
 * @param moves - the card's moves
 * @returns the move, null where the card can't go that way, or undefined for any other key
 */
function moveForKey(key: string, moves: CardMoves): (() => void) | null | undefined {
  if (key === 'ArrowUp') return moves.onEarlier;
  if (key === 'ArrowDown') return moves.onLater;
  if (key === 'ArrowLeft') return moves.onPreviousAct;
  if (key === 'ArrowRight') return moves.onNextAct;
  return undefined;
}

/**
 * One card's grip handlers and whether the card is picked up.
 *
 * @param code - the card's chapter code
 * @param moves - the card's four moves
 * @returns isPickedUp, onClick and onKeyDown for the card's grip button
 */
export function useCardPickUpKeys(code: string, moves: CardMoves) {
  const { pickedCode, setPickedCode } = useContext(BoardPickUpContext);
  const isPickedUp = pickedCode === code;

  /**
   * Space or Enter on the grip picks the card up or puts it down. A click with the pointer
   * (detail above 0) does nothing: the pointer drags the card instead.
   */
  function onClick(event: MouseEvent<HTMLButtonElement>) {
    if (event.detail !== 0) return;
    setPickedCode(isPickedUp ? null : code);
  }

  /** While the card is picked up: an arrow key moves it, Escape puts it down. */
  function onKeyDown(event: KeyboardEvent<HTMLButtonElement>) {
    if (!isPickedUp) return;
    if (event.key === 'Escape') {
      event.preventDefault();
      setPickedCode(null);
      return;
    }
    const move = moveForKey(event.key, moves);
    if (move === undefined) return;
    // An arrow key keeps the page from scrolling, even where the card can't go that way.
    event.preventDefault();
    move?.();
  }

  return { isPickedUp, onClick, onKeyDown };
}
