/**
 * ChapterBoard: the chapters as cards in act columns (story S1-E17-19).
 *
 * One column per act, then "No act", side by side in a box that scrolls sideways when they don't
 * fit (story 6.9, board E28: "The board scrolls sideways inside its box on tablets and phones"). A move (a drag, or a card's
 * "…" menu) shows at once and saves, and the chapter numbers follow (a failed save puts it back); a move that would renumber published
 * chapters asks first: the card waits in its new place and the yellow note over the board asks
 * (BoardMoveNotice; board E28, NEWLOOK-8b). After a move, focus goes back to the moved card, so a
 * keyboard user can keep moving it. While a card is dragged (CALM-9, board E28), a lifted copy
 * follows the pointer and a polite live region says where it would land ("Becomes chapter 4").
 * With the keyboard, Space picks the focused card up, the arrow keys move it and Space puts it
 * down (useBoardPickUp; board E28, NEWLOOK-8b); a second live region says each step.
 * Who uses it: StorylinePage. What it calls: useBoardMoves, useBoardDrag, lib/boardColumns.ts,
 * lib/boardDrag.ts, BoardColumnSection and BoardCardFace.
 */
import { DndContext, DragOverlay } from '@dnd-kit/core';
import { useEffect, useState, type ReactNode } from 'react';

import { Notice } from '@/components/ui/Notice';

import type { BoardMove, Storyline } from '../api/storyline';
import { useBoardDrag } from '../hooks/useBoardDrag';
import { useBoardMoves } from '../hooks/useBoardMoves';
import { BoardPickUpContext } from '../hooks/useBoardPickUp';
import { useChapterLabels } from '../hooks/useChapterLabels';
import { boardColumns, chapterNumbers, type BoardTarget } from '../lib/boardColumns';
import { numberAfterMove } from '../lib/boardDrag';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { boardMoveHintId } from './BoardCard';
import { BoardCardFace } from './BoardCardFace';
import { BoardColumnSection } from './BoardColumnSection';
import { BoardMoveNotice } from './BoardMoveNotice';

/** What the board needs. */
export interface ChapterBoardProps {
  slug: string;
  storyline: Storyline;
  refresh: () => Promise<void>;
  addChapter: (actId: string | null) => Promise<void>;
}

/** The words for where a dragged card would land: its new number, or "Lands here". */
function useGapLabel(storyline: Storyline, draggedCode: string | null, target: BoardTarget | null) {
  const { t } = useAtlasTranslation();
  if (draggedCode === null || target === null) return '';
  const number = numberAfterMove(storyline.chapters, storyline.acts, draggedCode, target);
  // A prologue, interlude or epilogue has no number, so the gap only says where it goes.
  if (number === null) return t('storyline.board.landsHere');
  return t('storyline.board.becomesChapter', { number });
}

/**
 * The card whose move waits for "Move it" or "Put it back", and its words ("Becomes chapter 11";
 * board E28), or null while no move waits.
 */
function useWaitingCard(storyline: Storyline, pendingMove: BoardMove | null) {
  const { t } = useAtlasTranslation();
  if (pendingMove === null) return null;
  // The storyline already draws the waiting move, so its numbers are the new ones.
  const number = chapterNumbers(storyline.chapters).get(pendingMove.chapterCode);
  const words =
    number === undefined
      ? t('storyline.board.landsHere')
      : t('storyline.board.becomesChapter', { number });
  return { code: pendingMove.chapterCode, words };
}

/** The lifted copy of the dragged card that follows the pointer (board E28). */
function LiftedCard(props: { slug: string; storyline: Storyline; code: string | null }) {
  const { t } = useAtlasTranslation();
  const labelOf = useChapterLabels(props.storyline.chapters);
  const chapter = props.storyline.chapters.find((candidate) => candidate.code === props.code);
  if (chapter === undefined) return null;
  // Who tells it, as on the card: the Narrator, a character's name, or nobody yet.
  const character = props.storyline.characters.find(
    (candidate) => candidate.id === chapter.povCharacterId,
  );
  const teller = chapter.povIsNarrator ? t('chapterPlan.narrator') : (character?.name ?? null);
  return (
    // Tilted 2.5 degrees with a deep shadow, as if picked up off the board.
    <div className="rotate-[2.5deg] cursor-grabbing rounded-card border border-border bg-surface shadow-popover">
      <BoardCardFace
        slug={props.slug}
        chapter={chapter}
        label={labelOf(chapter.code)}
        povName={teller}
        menu={<span className="size-8 flex-none" />}
        isCopy
      />
    </div>
  );
}

/**
 * The keyboard's pick-up (board E28): which card is held, and the words a screen reader hears
 * ("Chapter 4: picked up …", then "Chapter 5: put down.").
 *
 * @param labelOf - each chapter's label as the board shows it now
 * @returns the context value for the cards and the words for the live region
 */
function useKeyboardPickUp(labelOf: (code: string) => string) {
  const { t } = useAtlasTranslation();
  const [pickedCode, setPicked] = useState<string | null>(null);
  const [droppedCode, setDroppedCode] = useState<string | null>(null);

  /** Picks a card up (a code) or puts the held one down (null), remembering it for the words. */
  function setPickedCode(code: string | null) {
    setDroppedCode(code === null ? pickedCode : null);
    setPicked(code);
  }

  // The held card's label follows its moves ("Chapter 4" becomes "Chapter 5"), so each move is
  // heard again with the card's new place.
  let words = '';
  if (pickedCode !== null) {
    words = t('storyline.board.keyboard.pickedUp', { label: labelOf(pickedCode) });
  } else if (droppedCode !== null) {
    words = t('storyline.board.keyboard.putDown', { label: labelOf(droppedCode) });
  }
  return { pickUp: { pickedCode, setPickedCode }, words };
}

/**
 * What a screen reader hears while a card moves: where a dragged card would land ("Becomes
 * chapter 4"), and what the keyboard's pick-up did (picked up, moved, put down).
 */
function BoardLiveWords({
  dragWords,
  keyboardWords,
}: {
  dragWords: string;
  keyboardWords: string;
}) {
  return (
    <>
      <p aria-live="polite" className="sr-only">
        {dragWords}
      </p>
      <p aria-live="polite" className="sr-only">
        {keyboardWords}
      </p>
    </>
  );
}

/** Board E28: how a card moves, under the board; every card's grip points to it. */
function BoardMoveHint() {
  const { t } = useAtlasTranslation();
  return (
    <p id={boardMoveHintId} className="m-0 type-meta text-ink-muted">
      {t('storyline.board.moveHint')}
    </p>
  );
}

/**
 * Focus follows the moved card once the board has redrawn with it in its new place: its grip
 * while the keyboard holds it picked up, so the arrow keys keep moving it, else the card itself.
 * While a move waits for the writer's answer the note's "Put it back" holds the focus instead
 * (BoardMoveNotice), so this waits until the note closes.
 *
 * @param storyline - the board as drawn now (a new one after each move)
 * @param movedCode - the card moved last, or null
 * @param pickedCode - the card the keyboard holds, or null
 * @param isWaiting - whether a move waits for the writer's answer
 */
function useFocusMovedCard(
  storyline: Storyline,
  movedCode: string | null,
  pickedCode: string | null,
  isWaiting: boolean,
) {
  useEffect(() => {
    if (movedCode === null || isWaiting) return;
    const gripId = `atlas-board-grip-${movedCode}`;
    const targetId = pickedCode === movedCode ? gripId : `atlas-board-card-${movedCode}`;
    document.getElementById(targetId)?.focus();
  }, [storyline, movedCode, pickedCode, isWaiting]);
}

/** Over the board: the plain message after a failed move, and the note for a waiting move. */
function BoardNotes({
  moves,
  savedStoryline,
}: {
  moves: ReturnType<typeof useBoardMoves>;
  savedStoryline: Storyline;
}) {
  const { t } = useAtlasTranslation();
  return (
    <>
      {moves.failed && <Notice tone="error">{t('storyline.board.moveFailed')}</Notice>}
      {moves.pendingMove !== null && (
        <BoardMoveNotice
          storyline={savedStoryline}
          move={moves.pendingMove}
          onConfirm={() => void moves.confirm()}
          onClose={moves.cancel}
        />
      )}
    </>
  );
}

/**
 * The box the columns sit in (board E28, .board): columns of at least 220 px that share the width
 * and scroll sideways inside the box when they don't fit. It is a focusable, named region, so a
 * keyboard can scroll it too (WCAG 2.1.1).
 */
function BoardRegion({ children }: { children: ReactNode }) {
  const { t } = useAtlasTranslation();
  return (
    <div
      role="region"
      aria-label={t('storyline.board.regionLabel')}
      tabIndex={0}
      data-testid="atlas-board-region"
      className="tmc-focus grid min-w-0 auto-cols-[minmax(220px,1fr)] grid-flow-col items-start gap-4 overflow-x-auto pb-2"
    >
      {children}
    </div>
  );
}

/**
 * Renders the board.
 *
 * @returns the columns, the failure message, the dragged card's copy and the question dialog
 */
export function ChapterBoard({
  slug,
  storyline: savedStoryline,
  refresh,
  addChapter,
}: ChapterBoardProps) {
  const moves = useBoardMoves(savedStoryline, refresh);
  // The board draws a move as soon as it is made, before the database answers (design books 13).
  const storyline = moves.shownStoryline;
  const [movedCode, setMovedCode] = useState<string | null>(null);
  const columns = boardColumns(storyline.chapters, storyline.acts);
  // While a move waits, the cards keep the numbers readers see now (board E28: nothing has moved
  // yet); the waiting card says its new one.
  const labelOf = useChapterLabels(
    moves.pendingMove === null ? storyline.chapters : savedStoryline.chapters,
  );

  const keyboard = useKeyboardPickUp(labelOf);
  const { pickedCode } = keyboard.pickUp;

  useFocusMovedCard(storyline, movedCode, pickedCode, moves.pendingMove !== null);

  /** Moves a card and remembers it for the focus. */
  function move(code: string, target: BoardTarget) {
    setMovedCode(code);
    void moves.move(code, target);
  }

  const drag = useBoardDrag(storyline, move);
  const gapLabel = useGapLabel(storyline, drag.draggedCode, drag.target);
  const waiting = useWaitingCard(storyline, moves.pendingMove);

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <BoardNotes moves={moves} savedStoryline={savedStoryline} />
      <BoardLiveWords dragWords={gapLabel} keyboardWords={keyboard.words} />
      <BoardPickUpContext value={keyboard.pickUp}>
        <DndContext {...drag.contextProps}>
          <BoardRegion>
            {columns.map((column, columnIndex) => (
              <BoardColumnSection
                key={column.actId ?? 'no-act'}
                slug={slug}
                storyline={storyline}
                columns={columns}
                columnIndex={columnIndex}
                labelOf={labelOf}
                draggedCode={drag.draggedCode}
                dropTarget={drag.target}
                gapLabel={gapLabel}
                waiting={waiting}
                move={move}
                addChapter={addChapter}
              />
            ))}
          </BoardRegion>
          <DragOverlay>
            <LiftedCard slug={slug} storyline={storyline} code={drag.draggedCode} />
          </DragOverlay>
        </DndContext>
      </BoardPickUpContext>
      <BoardMoveHint />
    </div>
  );
}
