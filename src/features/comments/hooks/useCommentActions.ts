/**
 * useCommentActions: posting, replying and deleting on one chapter (story S1-E6-01).
 *
 * Who calls it: CommentComposer (post and reply) and CommentActions (delete, and its Undo). What
 * it calls: api/comments.ts → post_comment(), delete_comment() and restore_comment() (design books
 * item 14). After each, the chapter's comments are read again, so the list shows what the
 * database now holds.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useRef } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import type { ChapterAddress } from '@/features/reading/api/likes';

import {
  CommentError,
  deleteComment,
  postComment,
  restoreComment,
  type NewComment,
} from '../api/comments';

import { commentsQueryKey } from './useChapterComments';

/**
 * The error a call threw, as a CommentError.
 *
 * @param error - what it threw, or null
 * @returns the CommentError, an unreachable one for anything else, or null
 */
export function commentErrorOf(error: unknown): CommentError | null {
  if (error === null || error === undefined) return null;
  return error instanceof CommentError ? error : new CommentError('unreachable');
}

/**
 * Posts a comment or a reply on one chapter.
 *
 * @param address - the chapter
 * @returns post(comment) (resolves once saved), isPosting and the last failure
 */
export function usePostComment(address: ChapterAddress) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const post = useMutation({
    mutationFn: async (comment: NewComment) => postComment(await requireClient(), address, comment),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: commentsQueryKey(address, userId) }),
  });
  // The press in flight, if any. A double click fires both clicks before React has drawn the
  // button as disabled, so the second press reuses the first one's save instead of posting the
  // comment twice (NEWLOOK-QA break test).
  const inFlight = useRef<ReturnType<typeof post.mutateAsync> | null>(null);
  /** Saves the comment once, however many presses arrive while it saves. */
  function postOnce(comment: NewComment) {
    if (inFlight.current !== null) return inFlight.current;
    const saving = post.mutateAsync(comment).finally(() => {
      inFlight.current = null;
    });
    inFlight.current = saving;
    return saving;
  }
  return {
    post: postOnce,
    isPosting: post.isPending,
    failure: commentErrorOf(post.error),
  };
}

/**
 * Deletes comments on one chapter.
 *
 * @param address - the chapter
 * @returns remove(commentId), restore(commentId) (the Undo; throws when refused), isDeleting and
 *   the last failure
 */
export function useDeleteComment(address: ChapterAddress) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const remove = useMutation({
    mutationFn: async (commentId: string) => deleteComment(await requireClient(), commentId),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: commentsQueryKey(address, userId) }),
  });
  /** Undo: brings the comment back, then reads the list again. */
  async function restore(commentId: string) {
    await restoreComment(await requireClient(), commentId);
    await queryClient.invalidateQueries({ queryKey: commentsQueryKey(address, userId) });
  }
  return {
    remove: (commentId: string) => remove.mutateAsync(commentId),
    restore,
    isDeleting: remove.isPending,
    failure: commentErrorOf(remove.error),
  };
}
