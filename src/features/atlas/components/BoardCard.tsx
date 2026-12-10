/**
 * BoardCard: one chapter on the chapter board (story S1-E17-19; CALM-9, board E28).
 *
 * The card is a drag source and a drop zone (dnd-kit, set up in hooks/useBoardDrag.ts). The whole
 * card is the handle, so a writer can press and hold anywhere on it on a phone; the six-dot grip
 * says so. While it is dragged, the card stays in its place as a faint outline and a lifted copy
 * follows the pointer (ChapterBoard's DragOverlay). Its "…" menu (BoardCardMenu) does the same
 * four moves by keyboard or with one tap (WCAG 2.5.7). A card whose move renumbers published
 * chapters waits in its new place with a ring and "Becomes chapter N" until the writer answers
 * the note over the board (BoardMoveNotice; NEWLOOK-8b, board E28).
 * Who uses it: BoardColumnSection. What it calls: BoardCardFace, BoardCardMenu and dnd-kit.
 */
import { useDraggable, useDroppable } from '@dnd-kit/core';

import { ActionIcon } from '@/components/icons/ActionIcon';

import type { StorylineChapter } from '../api/storyline';
import { cardDropId } from '../lib/boardDrag';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { BoardCardFace } from './BoardCardFace';
import { BoardCardMenu, type BoardCardMenuProps } from './BoardCardMenu';

/** What the card needs: what it shows and its four move handlers. */
export interface BoardCardProps extends Omit<BoardCardMenuProps, 'title'> {
  slug: string;
  chapter: StorylineChapter;
  /** "Becomes chapter 11" while this card's move waits for the writer's answer; left out otherwise. */
  waitingWords?: string;
  /** "Chapter 3", "Prologue" … */
  label: string;
  /** The point-of-view character's name, or null. */
  povName: string | null;
}

/**
 * The card's look: a white card on the column, a faint outline while its copy is being dragged,
 * and a Revolver ring while its move waits for "Move it" or "Put it back".
 */
function cardClasses(isDragged: boolean, isWaiting: boolean): string {
  const base = 'touch-manipulation rounded-field border select-none [-webkit-touch-callout:none]';
  if (isDragged) {
    // Board E28: the old place shows a faint outline (opacity .45, an inset 2 px line ring).
    return `${base} border-transparent bg-transparent opacity-45 shadow-[inset_0_0_0_2px_var(--border)]`;
  }
  if (isWaiting) {
    // Board E28 (.chcard.moved): a 2 px ring in the selected colour, lifted with the float shadow.
    return `${base} cursor-grab border-2 border-(--quiet-pressed-bg) bg-surface-inner shadow-popover`;
  }
  // Board E28 (.chcard): a white card with the line edge and 12 px corners on the column's box.
  return `${base} cursor-grab border-border bg-surface-inner`;
}

/** "→ Becomes chapter 11" over a card whose move waits for the writer (board E28). */
function WaitingLine({ words }: { words: string }) {
  return (
    <p className="m-0 flex items-center gap-1 px-4 pt-3 type-meta font-semibold text-ink-heading">
      <ActionIcon name="arrowRight" size={16} />
      {words}
    </p>
  );
}

/**
 * Renders the card.
 *
 * @returns the list item with the chapter's details and its menu
 */
export function BoardCard(props: BoardCardProps) {
  const { t } = useAtlasTranslation();
  const { slug, chapter, label, povName } = props;
  const title = chapter.title === '' ? t('storyline.board.untitled') : chapter.title;
  // The card is dragged by its code, and other cards are dropped on it by "card:<code>".
  const draggable = useDraggable({ id: chapter.code });
  const droppable = useDroppable({ id: cardDropId(chapter.code) });
  return (
    <li
      ref={(node) => {
        draggable.setNodeRef(node);
        droppable.setNodeRef(node);
      }}
      id={`atlas-board-card-${chapter.code}`}
      tabIndex={-1}
      data-testid="atlas-board-card"
      className={cardClasses(draggable.isDragging, props.waitingWords !== undefined)}
      // Only the pointer listeners: the keyboard moves the card through its menu instead.
      {...draggable.listeners}
    >
      {props.waitingWords !== undefined && <WaitingLine words={props.waitingWords} />}
      <BoardCardFace
        slug={slug}
        chapter={chapter}
        label={label}
        povName={povName}
        menu={<BoardCardMenu title={title} {...props} />}
      />
    </li>
  );
}
