/**
 * BoardMoveNotice: "Move a published chapter?", the yellow note over the chapter board when a move
 * would renumber published chapters (story S1-E17-19: "the board asks first, because readers see
 * the new order", as Manage chapters does, S1-E3-04; board E28, NEWLOOK-8b).
 *
 * The card already waits in its new place with "Becomes chapter N" (BoardCard), and this note
 * says in words what the move does: "Corina counts too is published as chapter 9. In Act 3 it
 * becomes chapter 11, and chapters 10 and 11 become 9 and 10. Readers keep their place and their
 * comments." A chapter with no number (a prologue) gets the general sentence instead. "Move it"
 * sends the move; "Put it back", the safe choice, takes the focus when the note opens, so a
 * keyboard or a screen reader meets the question at once. Not a pop-up: one plain note, as the
 * new look asks of every question about the page itself.
 * Who uses it: ChapterBoard. What it calls: lib/boardColumns.ts (waitingMoveSummary) and the
 * onConfirm and onClose it is given (useBoardMoves).
 */
import { useEffect, useRef } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';

import type { BoardMove, Storyline } from '../api/storyline';
import { waitingMoveSummary, type WaitingMoveSummary } from '../lib/boardColumns';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the note needs. */
export interface BoardMoveNoticeProps {
  /** The storyline as saved, before the waiting move. */
  storyline: Storyline;
  /** The move that waits for the writer's answer. */
  move: BoardMove;
  onConfirm: () => void;
  onClose: () => void;
}

/** "1, 2 and 3" in the interface language (British English has no comma before "and"). */
function useListOf() {
  const { i18n } = useAtlasTranslation();
  const listLocale = i18n.language === 'en' ? 'en-GB' : i18n.language;
  const lists = new Intl.ListFormat(listLocale, { type: 'conjunction' });
  return (numbers: number[]) => lists.format(numbers.map(String));
}

/**
 * The note's sentence, built from what the move does to the numbers.
 *
 * @returns the words, or the general sentence when the chapter has no number
 */
function useMoveWords(storyline: Storyline, summary: WaitingMoveSummary | null): string {
  const { t } = useAtlasTranslation();
  const listOf = useListOf();
  if (summary === null) return t('storyline.board.confirm.body');
  // Step 1: what the chapter is now.
  const title = summary.title === '' ? t('storyline.board.untitled') : summary.title;
  const was = t(
    summary.isPublished ? 'storyline.board.confirm.was' : 'storyline.board.confirm.wasDraft',
    {
      title,
      from: summary.fromNumber,
    },
  );
  // Step 2: where it goes and its new number ("In Act 3 it becomes chapter 11").
  const actIndex = storyline.acts.findIndex((act) => act.id === summary.actId);
  const act = t('storyline.board.actNumber', { number: actIndex + 1 });
  let becomes = t('storyline.board.confirm.becomesHere', { to: summary.toNumber });
  if (!summary.isSameAct && summary.actId === null) {
    becomes = t('storyline.board.confirm.becomesNoAct', { to: summary.toNumber });
  } else if (!summary.isSameAct) {
    becomes = t('storyline.board.confirm.becomesIn', { act, to: summary.toNumber });
  }
  // Step 3: the other chapters whose numbers change, then what readers keep.
  const others = summary.othersFrom.length;
  let tail = t('storyline.board.confirm.othersNone');
  if (others > 0) {
    tail = t(
      others === 1 ? 'storyline.board.confirm.othersOne' : 'storyline.board.confirm.othersMany',
      {
        from: listOf(summary.othersFrom),
        to: listOf(summary.othersTo),
      },
    );
  }
  return `${was} ${becomes}${tail} ${t('storyline.board.confirm.readersKeep')}`;
}

/**
 * Renders the note.
 *
 * @returns the yellow note with Move it and Put it back
 */
export function BoardMoveNotice({ storyline, move, onConfirm, onClose }: BoardMoveNoticeProps) {
  const { t } = useAtlasTranslation();
  const words = useMoveWords(storyline, waitingMoveSummary(storyline.chapters, move));
  const safeChoiceRef = useRef<HTMLButtonElement>(null);
  // The safe choice takes the focus as the note opens, for each new waiting move.
  useEffect(() => {
    safeChoiceRef.current?.focus();
  }, [move]);

  return (
    <div
      role="group"
      aria-labelledby="atlas-board-move-heading"
      aria-describedby="atlas-board-move-body"
      data-testid="atlas-board-move-notice"
      className="flex items-start gap-3 rounded-field bg-card-yellow px-4 py-3 text-on-card"
    >
      <ActionIcon name="info" size={20} />
      <div className="flex min-w-0 flex-col gap-1">
        <p id="atlas-board-move-heading" className="m-0 type-label">
          {t('storyline.board.confirm.heading')}
        </p>
        <p id="atlas-board-move-body" className="m-0 type-body">
          {words}
        </p>
        <ButtonRow className="mt-2">
          <Button onClick={onConfirm}>{t('storyline.board.confirm.move')}</Button>
          <Button ref={safeChoiceRef} variant="secondary" onClick={onClose}>
            {t('storyline.board.confirm.keep')}
          </Button>
        </ButtonRow>
      </div>
    </div>
  );
}
