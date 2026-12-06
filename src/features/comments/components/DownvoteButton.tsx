/**
 * DownvoteButton: the private Downvote in a comment's action row (story S1-E6-04; the small
 * underlined word "Downvote" between Reply and Report on board B03-ReaderComments, NEWLOOK-5b).
 *
 * It is a toggle (aria-pressed) named "Downvote, only moderators see it" with the comment's author
 * for screen readers, as the board names it. It
 * shows only the reader's own vote: nobody sees a count, the comment's author included (criterion
 * 1). Once pressed it turns dark and semibold, and CommentActions shows the board's line under the row ("Downvote
 * sent. It's private …"), so the state shows in words as well as colour; a failure shows beside it.
 * Who uses it: CommentActions, on other people's live comments for a signed-in reader.
 * What it calls: useDownvoteComment → downvote_comment().
 */
import type { ChapterAddress } from '@/features/reading/api/likes';
import { cn } from '@/lib/utils';

import type { ChapterComment } from '../api/comments';
import { useDownvoteComment } from '../hooks/useDownvoteComment';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { metaActionClassName } from './metaActionClassName';

/** What the button needs. */
export interface DownvoteButtonProps {
  address: ChapterAddress;
  comment: ChapterComment;
}

/**
 * Renders the button, and a failure beside it.
 *
 * @returns the button
 */
export function DownvoteButton({ address, comment }: DownvoteButtonProps) {
  const { t } = useCommentsTranslation();
  const downvote = useDownvoteComment(address, comment.id);
  const name = comment.author.displayName;
  return (
    <>
      <button
        type="button"
        aria-pressed={comment.isDownvotedByMe}
        aria-label={`${t('downvote.label')}, ${t('downvote.onlyModerators')} ${t('comment.reportLabel', { name })}`}
        onClick={() => {
          // A second press while saving would race the first; it is ignored.
          if (!downvote.isSaving) downvote.setDownvoted(!comment.isDownvotedByMe);
        }}
        className={cn(metaActionClassName, comment.isDownvotedByMe && 'font-semibold text-ink')}
      >
        {t('downvote.label')}
      </button>
      {downvote.failure !== null && (
        <span role="alert" className="type-body text-destructive">
          {t(
            `downvote.failures.${downvote.failure.failure === 'read_only' ? 'read_only' : 'other'}`,
          )}
        </span>
      )}
    </>
  );
}
