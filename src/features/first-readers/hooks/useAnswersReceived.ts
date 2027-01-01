/**
 * useAnswersReceived: one reader's answers in the writer's Inbox, and Delete (story S1-E3-24).
 *
 * Who calls it: AnswersFromReader. What it calls: api/firstReading.ts.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { deleteFirstReaderAnswer, fetchAnswersReceived } from '../api/firstReading';

/**
 * Follows the answers one reader sent about one shared chapter.
 *
 * @param answersId - the id the notification carries
 * @returns received (null when none are left), isPending, loadFailed; remove(answerId), which
 *   answers whether it worked; isRemoving
 */
export function useAnswersReceived(answersId: string) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const answersKey = ['first-reader-answers', userId, answersId];
  const answers = useQuery({
    queryKey: answersKey,
    enabled: userId !== null,
    queryFn: async () => fetchAnswersReceived(await requireClient(), answersId),
  });
  const removal = useMutation({
    mutationFn: async (answerId: string) =>
      deleteFirstReaderAnswer(await requireClient(), answerId),
    onSettled: () => queryClient.invalidateQueries({ queryKey: answersKey }),
  });
  return {
    received: answers.data ?? null,
    isPending: answers.isPending,
    loadFailed: answers.isError,
    remove: async (answerId: string): Promise<boolean> => {
      try {
        await removal.mutateAsync(answerId);
        return true;
      } catch {
        // The button says that it didn't work; nothing was deleted.
        return false;
      }
    },
    isRemoving: removal.isPending,
  };
}
