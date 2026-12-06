/**
 * CommentActions: the row under a comment's bubble: the reactions, then at the far end "Reply ·
 * Downvote · Report" in small underlined words (story S1-E6-01; board B03-ReaderComments, the
 * kit's `.cacts`, NEWLOOK-5b).
 *
 * - Reply (top-level comments only: replies go one level deep), in the link colour, opens the
 *   reply box.
 * - Delete, for the author and for the story's writer (criterion 3), deletes at once and offers
 *   "Comment deleted. Undo" for 8 seconds (design books item 14; it asked "Delete this comment?"
 *   before).
 * - Report is the shared ReportButton in its meta look (S1-E10-01; CLAUDE.md rule 6, DSA art. 16),
 *   on everyone else's comments, last in the row.
 * - Downvote (S1-E6-04), private, the word "Downvote" on everyone else's live comments for a
 *   signed-in reader; its name says only moderators see it, and the line under the row says so
 *   once it is on.
 * The reactions (S1-E6-02, CommentReactions) come first in the row, through the `before` slot.
 * Who uses it: CommentItem. What it calls: useDeleteComment → delete_comment() (and
 * restore_comment() from the Undo note, useUndo); ReportButton.
 */
import type { ReactNode } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';
import type { ChapterAddress } from '@/features/reading/api/likes';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { errorShownByHook } from '@/lib/errorShownByHook';
import { useUndo } from '@/lib/undo/useUndo';

import type { ChapterComment } from '../api/comments';
import { useDeleteComment } from '../hooks/useCommentActions';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { DownvoteButton } from './DownvoteButton';
import { metaActionClassName } from './metaActionClassName';

/** What the row needs. */
export interface CommentActionsProps {
  address: ChapterAddress;
  comment: ChapterComment;
  /** Null on a reply (no replies to replies); otherwise opens the reply box. */
  onReply: (() => void) | null;
  /** What comes first in the row (the reactions, S1-E6-02). */
  before?: ReactNode;
}

/**
 * Delete, which deletes at once and offers "Comment deleted. Undo" for 8 seconds (design books
 * item 14: no question first), and a failure beside it.
 *
 * @returns the delete control for the author or the story's writer
 */
function DeleteControl({ address, comment }: { address: ChapterAddress; comment: ChapterComment }) {
  const { t } = useCommentsTranslation();
  const deleting = useDeleteComment(address);
  const { offerUndo } = useUndo();
  const name = comment.author.displayName;

  /** Deletes, then offers Undo; a refusal shows beside the button instead. */
  async function deleteNow() {
    await deleting.remove(comment.id);
    offerUndo({ message: t('comment.deletedUndo'), undo: () => deleting.restore(comment.id) });
  }

  return (
    <>
      <button
        type="button"
        className={metaActionClassName}
        disabled={deleting.isDeleting}
        onClick={() => void deleteNow().catch(errorShownByHook)}
      >
        {t('comment.delete')}
        <span className="sr-only"> {t('comment.reportLabel', { name })}</span>
      </button>
      {deleting.failure !== null && (
        <span role="alert" className="type-body text-destructive">
          {t(`failures.${deleting.failure.failure}`)}
        </span>
      )}
    </>
  );
}

/**
 * Which actions the row offers this reader.
 *
 * @param comment - the comment
 * @param isSignedIn - whether the reader is signed in
 * @param canHaveReplies - false on a reply (replies go one level deep)
 * @returns mayReply, mayDownvote and mayReport
 */
function whatTheReaderMayDo(comment: ChapterComment, isSignedIn: boolean, canHaveReplies: boolean) {
  // A live comment, or the author's own hidden one, still has its actions.
  const isLive = comment.state === 'live' || comment.state === 'hidden';
  return {
    mayReply: canHaveReplies && isLive,
    // Downvotes are for signed-in readers, on someone else's comment that is up (S1-E6-04).
    mayDownvote: isSignedIn && !comment.isMine && comment.state === 'live',
    mayReport: !comment.isMine && isLive,
  };
}

/**
 * Reply, with the author's name for screen readers.
 *
 * @returns the button
 */
function ReplyButton({ name, onReply }: { name: string; onReply: () => void }) {
  const { t } = useCommentsTranslation();
  return (
    <button type="button" className={`${metaActionClassName} text-link`} onClick={onReply}>
      {t('comment.reply')}
      <span className="sr-only"> {name}</span>
    </button>
  );
}

/**
 * Renders the row.
 *
 * @returns the actions this reader may take
 */
export function CommentActions({ address, comment, onReply, before }: CommentActionsProps) {
  const { t } = useCommentsTranslation();
  const { userId } = useSession();
  const name = comment.author.displayName;
  const { mayReply, mayDownvote, mayReport } = whatTheReaderMayDo(
    comment,
    userId !== null,
    onReply !== null,
  );
  // Board B03: the reactions at the start, then the words at the far end, joined by middots.
  return (
    <div className="mt-2 flex flex-col gap-2">
      <div className="flex flex-wrap items-center gap-2">
        {before}
        <span className="flex-1" aria-hidden="true" />
        <ul className="meta-line items-center">
          {mayReply && onReply !== null && (
            <li>
              <ReplyButton name={name} onReply={onReply} />
            </li>
          )}
          {mayDownvote && (
            <li>
              <DownvoteButton address={address} comment={comment} />
            </li>
          )}
          {comment.canDelete && (
            <li>
              <DeleteControl address={address} comment={comment} />
            </li>
          )}
          {mayReport && (
            <li>
              <ReportButton
                itemType="comment"
                itemReference={comment.id}
                itemLabel={t('comment.reportLabel', { name })}
                look="meta"
              />
            </li>
          )}
        </ul>
      </div>
      {mayDownvote && comment.isDownvotedByMe && (
        <p className="m-0 type-meta text-ink-muted">{t('downvote.sent')}</p>
      )}
    </div>
  );
}
