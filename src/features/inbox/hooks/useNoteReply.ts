/**
 * useNoteReply: answers a note on a chapter from the Inbox (NEWLOOK-9a; board E12: "a reply that
 * goes into the chapter's notes, not into Messages").
 *
 * The reply is an ordinary reply to the comment, posted through post_comment() with reply_to, so
 * the account gate, the comment limit and the writer's pause all apply as they do in the reader;
 * the database keeps replies one level deep, so a note that is itself a reply is answered in the
 * same thread.
 * Who calls it: InboxNotePanel. What it calls: postComment() in the comments API.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { postComment } from '@/features/comments/api/comments';

/** Where the note sits and which comment the reply answers. */
export interface NoteReplyTarget {
  storySlug: string;
  chapterCode: string;
  commentId: string;
}

/**
 * Posts replies to one note.
 *
 * @param target - the chapter and the comment
 * @returns reply(body) (a promise, so the form can empty its box), isPosting, isPosted, isFailed
 */
export function useNoteReply(target: NoteReplyTarget) {
  const queryClient = useQueryClient();
  const mutation = useMutation({
    mutationFn: async (body: string) =>
      postComment(
        await requireClient(),
        { storySlug: target.storySlug, chapterCode: target.chapterCode },
        { body, isSpoiler: false, replyTo: target.commentId },
      ),
    // The chapter's comments read again next time the reader opens it.
    onSuccess: async () =>
      queryClient.invalidateQueries({
        queryKey: ['chapter-comments', target.storySlug, target.chapterCode],
      }),
  });
  return {
    reply: (body: string) => mutation.mutateAsync(body),
    isPosting: mutation.isPending,
    isPosted: mutation.isSuccess,
    isFailed: mutation.isError,
  };
}
