/**
 * NoteLikeButton: "31 likes" in a note's line, in a paragraph's notes (board B03-ReaderComments,
 * the kit's `.notes .acts`: "Reply · 31 likes · Report"; NEWLOOK-5b).
 *
 * A like on a note is the heart reaction (story S1-E6-02): the words count the hearts, and a
 * signed-in reader presses them to give or take back their own (aria-pressed says which). The
 * other five reactions stay with the comment in the list under the chapter, where each paragraph's
 * comments show too. A visitor sees the count as words only; nothing shows while a note has no
 * like and the reader can't give one.
 * Who uses it: CommentActions, inside a note's bubble. What it calls: useReactToComment →
 * react_to_comment().
 */
import { useSession } from '@/features/auth/hooks/useSession';
import type { ChapterAddress } from '@/features/reading/api/likes';
import { cn } from '@/lib/utils';

import type { ChapterComment } from '../api/comments';
import { useReactToComment } from '../hooks/useReactToComment';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { metaActionClassName } from './metaActionClassName';

/**
 * Renders the likes.
 *
 * @param props.address - the chapter the note is on
 * @param props.comment - the note
 * @returns the button, the count as words for a visitor, or nothing
 */
export function NoteLikeButton(props: { address: ChapterAddress; comment: ChapterComment }) {
  const { address, comment } = props;
  const { t } = useCommentsTranslation();
  const { userId } = useSession();
  const reacting = useReactToComment(address, comment.id);
  const count = comment.reactions.counts.heart ?? 0;
  const isMine = comment.reactions.mine === 'heart';
  const words = count === 0 ? t('note.like') : t('note.likes', { count });
  // Step 1: a visitor reads the count only.
  if (userId === null) {
    return count === 0 ? null : <span>{words}</span>;
  }
  // Step 2: a signed-in reader gives or takes back the heart.
  return (
    <button
      type="button"
      aria-pressed={isMine}
      aria-label={`${words}. ${t('note.likeLabel', { name: comment.author.displayName })}`}
      onClick={() => reacting.react(isMine ? null : 'heart')}
      className={cn(metaActionClassName, isMine && 'font-semibold text-ink')}
    >
      {words}
    </button>
  );
}
