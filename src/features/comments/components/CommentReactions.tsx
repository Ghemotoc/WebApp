/**
 * CommentReactions: the reaction chips under a comment and the "Add a reaction" picker
 * (story S1-E6-02; board 3.5, comment 1).
 *
 * - A chip for every kind someone picked, in the board's order: its icon and count. The reader's
 *   own is filled with a tick and aria-pressed (DoD pill system: never colour alone). Its
 *   name is read out as "Heart, 4, your reaction".
 * - "Add a reaction" (a + in a chip of its own, board B03) opens a group of the six; picking one sets it, picking
 *   the reader's own again takes it away (one per person, criterion 1). Escape closes the group.
 * - A visitor sees the counts only. The database refuses a read-only account, and the reason
 *   shows under the row.
 * Who uses it: CommentItem, in CommentActions' `before` slot. What it calls: useReactToComment.
 */
import { useRef, useState, type KeyboardEvent } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { useSession } from '@/features/auth/hooks/useSession';
import type { ChapterAddress } from '@/features/reading/api/likes';
import { cn } from '@/lib/utils';

import type { ChapterComment } from '../api/comments';
import {
  REACTION_KINDS,
  type CommentReactions as Reactions,
  type ReactionKind,
} from '../api/reactions';
import { useReactToComment } from '../hooks/useReactToComment';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { ReactionIcon } from './ReactionIcon';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * The chip's shape (board B03, the kit's `.rx`): 28 px tall with the 12 px field corner, the icon
 * and the count in 13 px semibold; its ::after layer makes the touch target 44 px tall (DoD).
 */
const chipShape =
  "relative inline-flex h-7 items-center justify-center gap-1 rounded-field border px-2 type-meta leading-none font-semibold whitespace-nowrap after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-['']";

/** The kinds that have a chip: picked at least once, in the board's order. */
function pickedKinds(reactions: Reactions): ReactionKind[] {
  return REACTION_KINDS.filter((kind) => (reactions.counts[kind] ?? 0) > 0);
}

/**
 * One chip. For a visitor it is plain text; for a signed-in reader a toggle button.
 *
 * @returns the chip
 */
function ReactionChip(props: {
  kind: ReactionKind;
  count: number;
  isMine: boolean;
  onPick: (() => void) | null;
}) {
  const { t, i18n } = useCommentsTranslation();
  const name = t(`reactions.names.${props.kind}`);
  const count = props.count.toLocaleString(dateLocaleFor(i18n.language));
  const label = props.isMine
    ? t('reactions.chipMine', { name, count })
    : t('reactions.chip', { name, count });
  const look = props.isMine
    ? 'border-chip-on bg-chip-on text-chip-on-text'
    : 'border-border bg-paper text-ink';
  // Step 1: a visitor can't react, so the chip only says how many.
  if (props.onPick === null) {
    return (
      <span className={cn(chipShape, look)}>
        <ReactionIcon kind={props.kind} size={16} />
        <span aria-hidden="true">{count}</span>
        <span className="sr-only">{label}</span>
      </span>
    );
  }
  // Step 2: a signed-in reader toggles it; the name says whether it is theirs.
  return (
    <button
      type="button"
      aria-pressed={props.isMine}
      aria-label={label}
      onClick={props.onPick}
      className={cn(chipShape, look, !props.isMine && 'hover:bg-tint')}
    >
      {props.isMine && <CheckIcon />}
      <ReactionIcon kind={props.kind} size={16} />
      {count}
    </button>
  );
}

/** The "Add a reaction" chip: the chip's shape with a muted + (board B03). */
const addChipClassName = cn(
  chipShape,
  'cursor-pointer border-border bg-paper text-ink-muted hover:bg-tint',
);

/**
 * The open picker: the six reactions as 44 px buttons.
 *
 * @returns the group
 */
function ReactionPicker(props: {
  mine: ReactionKind | null;
  onPick: (kind: ReactionKind) => void;
  onClose: () => void;
}) {
  const { t } = useCommentsTranslation();
  // Escape closes the picker and puts focus back on "Add a reaction" (the caller does that).
  const closeOnEscape = (event: KeyboardEvent) => {
    if (event.key === 'Escape') props.onClose();
  };
  return (
    <div
      role="group"
      aria-label={t('reactions.pick')}
      className="mt-2 inline-flex flex-wrap gap-1 rounded-field border border-hairline bg-paper p-1 shadow-popover"
    >
      {REACTION_KINDS.map((kind) => (
        <button
          key={kind}
          type="button"
          aria-label={t(`reactions.names.${kind}`)}
          aria-pressed={props.mine === kind}
          onClick={() => props.onPick(kind)}
          onKeyDown={closeOnEscape}
          className={cn(
            'inline-flex h-11 w-11 items-center justify-center rounded-field',
            props.mine === kind ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading hover:bg-tint',
          )}
        >
          <ReactionIcon kind={kind} size={18} />
        </button>
      ))}
    </div>
  );
}

/**
 * Renders a comment's reactions. Only a live comment has them (a marker or a hidden comment
 * can't be reacted to).
 *
 * @returns the chips, the add button and the picker, or nothing
 */
export function CommentReactions({
  address,
  comment,
}: {
  address: ChapterAddress;
  comment: ChapterComment;
}) {
  const { t } = useCommentsTranslation();
  const { userId } = useSession();
  const [isPickerOpen, setIsPickerOpen] = useState(false);
  const addButton = useRef<HTMLButtonElement>(null);
  const reacting = useReactToComment(address, comment.id);
  if (comment.state !== 'live') return null;
  const { reactions } = comment;
  const isSignedIn = userId !== null;
  // Picking the reader's own kind takes it away; the database does the same check.
  const pick = (kind: ReactionKind) => {
    reacting.react(kind === reactions.mine ? null : kind);
    setIsPickerOpen(false);
  };
  const closePicker = () => {
    setIsPickerOpen(false);
    addButton.current?.focus();
  };
  return (
    <div className="flex flex-col items-start">
      <div className="flex flex-wrap items-center gap-2">
        {pickedKinds(reactions).map((kind) => (
          <ReactionChip
            key={kind}
            kind={kind}
            count={reactions.counts[kind] ?? 0}
            isMine={reactions.mine === kind}
            onPick={isSignedIn ? () => pick(kind) : null}
          />
        ))}
        {isSignedIn && (
          <button
            ref={addButton}
            type="button"
            aria-label={t('reactions.add')}
            aria-expanded={isPickerOpen}
            onClick={() => setIsPickerOpen(!isPickerOpen)}
            className={addChipClassName}
          >
            <PlusIcon />
          </button>
        )}
      </div>
      {isPickerOpen && <ReactionPicker mine={reactions.mine} onPick={pick} onClose={closePicker} />}
      {reacting.failure !== null && (
        <p role="alert" className="m-0 mt-1 type-body text-destructive">
          {t(
            `reactions.failures.${reacting.failure.failure === 'read_only' ? 'read_only' : 'other'}`,
          )}
        </p>
      )}
    </div>
  );
}

/** The + on "Add a reaction" (a plain icon: plus is allowed, DoD design rules). */
function PlusIcon() {
  return (
    <svg
      width="16"
      height="16"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      <path d="M5 12h14" />
      <path d="M12 5v14" />
    </svg>
  );
}
