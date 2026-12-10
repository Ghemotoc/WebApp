/**
 * useBoardMoves: moving chapters on the board, with the question first when readers would see a
 * new order (story S1-E17-19; as Manage chapters does, S1-E3-04).
 *
 * A move shows on the board at once (design books item 13: a drag answers within 100 ms) and goes
 * to the database. When the database answers that published chapters would change order, nothing
 * has moved yet: the move waits as `pendingMove`, and the card stays drawn in its new place with
 * "Becomes chapter N" (board E28, NEWLOOK-8b) until the writer answers "Move it" (it is sent,
 * confirmed) or "Put it back" (the card goes back). Another move first drops the waiting one. A
 * failed move puts the card back and says so plainly.
 * Who calls it: ChapterBoard. What it calls: lib/boardColumns.ts for the new order and
 * api/storyline.ts → place_chapter_on_board(); then the refresh it is given.
 */
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { placeChapterOnBoard, type BoardMove, type Storyline } from '../api/storyline';
import { chaptersAfterMove, orderAfterMove, type BoardTarget } from '../lib/boardColumns';

/**
 * Follows the board's moves.
 *
 * @param storyline - the storyline the board shows
 * @param refresh - reads the storyline again after a move
 * @returns shownStoryline (the storyline with the move in flight drawn in), move (a chapter to a
 *   column and place), pendingMove (waiting for the question), confirm, cancel and failed (true
 *   after a move didn't save)
 */
export function useBoardMoves(storyline: Storyline, refresh: () => Promise<void>) {
  const [pendingMove, setPendingMove] = useState<BoardMove | null>(null);
  const [failed, setFailed] = useState(false);
  // The move on its way to the database, drawn on the board until the fresh storyline arrives.
  const [shownMove, setShownMove] = useState<BoardMove | null>(null);
  const movedStoryline: Storyline =
    shownMove === null
      ? storyline
      : { ...storyline, chapters: chaptersAfterMove(storyline.chapters, shownMove) };
  // A move waiting for the writer's answer is drawn in its new place too (board E28).
  const shownStoryline: Storyline =
    pendingMove === null
      ? movedStoryline
      : { ...storyline, chapters: chaptersAfterMove(storyline.chapters, pendingMove) };

  /** Sends one move; keeps it waiting when the writer has to agree first. */
  async function send(boardMove: BoardMove, isConfirmed: boolean): Promise<void> {
    // Step 1: the card lands at once.
    setFailed(false);
    setShownMove(boardMove);
    try {
      const outcome = await placeChapterOnBoard(await requireClient(), boardMove, isConfirmed);
      if (outcome === 'needs_confirmation') {
        // Step 2a: nothing moved yet; the card waits in its new place while the note asks.
        setShownMove(null);
        setPendingMove(boardMove);
        return;
      }
      // Step 2b: saved; the fresh storyline replaces the drawn move.
      setPendingMove(null);
      await refresh();
      setShownMove(null);
    } catch {
      // Step 2c: the card goes back, the note says so and the board reads again.
      setShownMove(null);
      setPendingMove(null);
      setFailed(true);
      await refresh();
    }
  }

  return {
    shownStoryline,
    pendingMove,
    failed,
    move: async (chapterCode: string, target: BoardTarget) => {
      // A new move drops the one still waiting, and starts from the order as it is saved.
      setPendingMove(null);
      const order = orderAfterMove(
        movedStoryline.chapters,
        movedStoryline.acts,
        chapterCode,
        target,
      );
      await send({ chapterCode, actId: target.actId, order }, false);
    },
    confirm: async () => {
      if (pendingMove !== null) await send(pendingMove, true);
    },
    cancel: () => setPendingMove(null),
  };
}
