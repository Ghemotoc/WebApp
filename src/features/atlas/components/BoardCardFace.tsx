/**
 * BoardCardFace: what a chapter card on the chapter board shows (story S1-E17-19: "each card
 * shows its label (Prologue, Chapter 3, Epilogue…), title, POV, status, words against target and
 * in-world date"; CALM-9, board E28).
 *
 * The board's layout (new look, NEWLOOK-8b): a six-dot grip on the left, which says the card can be
 * dragged; a meta line with what readers see in bold and the label ("Published · Chapter 3",
 * "Draft · Chapter 16"); the title as a link to the chapter in the writing view; the round "…"
 * menu on the right; then one grey line of facts ("Told by Ana · 2,400 words"). The planning
 * status (Drafting, Done) lives in the chapter's plan, not on the card, as board E28 draws it
 * (docs/board-fixes.md). The same face is drawn twice while a card is
 * dragged: on the board, and as the lifted copy that follows the pointer (isCopy), which has no
 * link and no menu, so a keyboard or a screen reader never meets it.
 * Who uses it: BoardCard and ChapterBoard (the lifted copy). What it calls: MetaLine and the menu
 * it is given.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { MetaLine } from '@/components/ui/MetaLine';

import type { StorylineChapter } from '../api/storyline';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the face needs. */
export interface BoardCardFaceProps {
  slug: string;
  chapter: StorylineChapter;
  /** "Chapter 3", "Prologue" … */
  label: string;
  /** The point-of-view character's name, or null. */
  povName: string | null;
  /** The card's "…" menu; null on the lifted copy. */
  menu: ReactNode;
  /** The grip as a pick-up button (BoardCardGrip) on the board; left out, a plain picture. */
  grip?: ReactNode;
  /** True for the lifted copy that follows the pointer. */
  isCopy?: boolean;
}

/** The words written, against the target when there is one. */
function useWordsText(chapter: StorylineChapter): string {
  const { t, i18n } = useAtlasTranslation();
  const numbers = new Intl.NumberFormat(i18n.language);
  if (chapter.wordTarget === null) {
    return t('storyline.board.words', {
      count: chapter.wordCount,
      words: numbers.format(chapter.wordCount),
    });
  }
  return t('chapterPlan.wordsOfTarget', {
    words: numbers.format(chapter.wordCount),
    target: numbers.format(chapter.wordTarget),
  });
}

/** The grey line of facts: who tells it and the words ("Told by Mara Rus · 2,400 words"). */
function CardFacts({ chapter, povName }: { chapter: StorylineChapter; povName: string | null }) {
  const { t } = useAtlasTranslation();
  const words = useWordsText(chapter);
  const teller =
    povName === null ? t('storyline.board.noPov') : t('storyline.board.toldBy', { name: povName });
  // The in-world date lives on the Timeline, not on the card. Board E28: the line wraps on a
  // narrow card rather than cutting the words off.
  return <p className="m-0 type-meta break-words text-ink-muted">{`${teller} · ${words}`}</p>;
}

/**
 * What readers see of the chapter, the card's first word: Published, Scheduled or Draft.
 *
 * @param status - the chapter's reader-side status
 * @returns the locale key of the word
 */
function readersStateKey(status: string): string {
  if (status === 'published') return 'storyline.board.published';
  if (status === 'scheduled') return 'storyline.board.scheduled';
  return 'storyline.board.draft';
}

/** The title: a link to the writing view on the board, plain words on the lifted copy. */
function CardTitle({
  slug,
  chapter,
  isCopy,
}: Pick<BoardCardFaceProps, 'slug' | 'chapter' | 'isCopy'>) {
  const { t } = useAtlasTranslation();
  const title = chapter.title === '' ? t('storyline.board.untitled') : chapter.title;
  const classes = 'type-label break-words text-ink-heading';
  if (isCopy === true) return <span className={classes}>{title}</span>;
  return (
    <Link
      to={`/write/s/${slug}/c/${chapter.code}`}
      className={`${classes} self-start no-underline hover:underline`}
    >
      {title}
    </Link>
  );
}

/**
 * Renders the face.
 *
 * @returns the grip, the meta line, the title, the menu and the facts
 */
export function BoardCardFace({
  slug,
  chapter,
  label,
  povName,
  menu,
  grip,
  isCopy,
}: BoardCardFaceProps) {
  const { t } = useAtlasTranslation();
  return (
    // Board E28 (.chcard): 12 px above and below, the grip's 24 px on the left, 4 px on the
    // right beside the "…", 4 px between the lines.
    <div className="relative flex flex-col gap-1 py-3 pr-1 pl-6">
      {/* The grip shows that the card can be dragged (the whole card is the handle); on the board
          it is also the keyboard's pick-up button (BoardCardGrip). It sits in the card's left
          padding, so the words keep the full width board E28 gives them. */}
      {grip ?? (
        <span
          aria-hidden="true"
          className="absolute top-3 left-0 grid h-8 w-6 cursor-grab place-items-center text-ink-muted"
        >
          <ActionIcon name="grip" size={16} />
        </span>
      )}
      <div className="flex items-start gap-2">
        <div className="flex min-w-0 flex-1 flex-col gap-1">
          <MetaLine
            facts={[{ text: t(readersStateKey(chapter.status)), kind: 'state' }, { text: label }]}
          />
          <CardTitle slug={slug} chapter={chapter} isCopy={isCopy} />
        </div>
        {menu}
      </div>
      <CardFacts chapter={chapter} povName={povName} />
    </div>
  );
}
