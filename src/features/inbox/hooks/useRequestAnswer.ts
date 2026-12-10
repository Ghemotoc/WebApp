/**
 * useRequestAnswer: Accept or Decline a message request straight from its row in the Inbox
 * (NEWLOOK-9a; board E11: "Accept on a request is plum; Decline and Block are quiet and tell
 * nobody").
 *
 * Accept lets both write and moves the chat to Messages. Decline is the existing "Delete
 * request": the request leaves the lists and the sender is never told (S1-E9-01). The chat's own
 * hook (useConversation) asks for the whole chat every 5 seconds, so each row uses this small one
 * instead, which only answers and then refreshes the Messages lists.
 * Who calls it: InboxRequestRow. What it calls: answerRequest() in the messages API.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { answerRequest } from '@/features/messages/api/messages';
import { messagesKeys } from '@/features/messages/hooks/useMessages';

/** The two answers a row offers; Block has its own dialog. */
export type RowAnswer = 'accept' | 'decline';

/**
 * Answers one request.
 *
 * @param handle - the sender's username
 * @returns answer(choice), the answer given once it succeeded, isAnswering and isFailed
 */
export function useRequestAnswer(handle: string) {
  const queryClient = useQueryClient();
  const mutation = useMutation({
    // Decline is the database's "delete": the sender is never told.
    mutationFn: async (choice: RowAnswer) =>
      answerRequest(await requireClient(), handle, choice === 'accept' ? 'accept' : 'delete'),
    // The list (and the top bar's count) read again, so the row turns into a message or goes.
    onSuccess: async () => queryClient.invalidateQueries({ queryKey: messagesKeys.all }),
  });
  return {
    answer: (choice: RowAnswer) => mutation.mutate(choice),
    answered: mutation.isSuccess ? mutation.variables : null,
    isAnswering: mutation.isPending,
    isFailed: mutation.isError,
  };
}
