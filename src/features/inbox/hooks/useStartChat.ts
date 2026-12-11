/**
 * useStartChat: sends the first message of a new chat from the Inbox's New chat dialog (NEWLOOK-9a;
 * board E14-InboxNewChat; story S1-E9-01).
 *
 * The database decides whether the message may go (send_message(): can_message(), blocks and the
 * under-18 rules; nothing is loosened here). Someone who doesn't follow the reader back gets it as
 * a message request. Once sent, the chat list is read again so the new chat shows in the Inbox.
 * Who calls it: InboxNewChatDialog. What it calls: sendMessage → send_message().
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { sendMessage } from '@/features/messages/api/messages';
import { messagesFailureOf, messagesKeys } from '@/features/messages/hooks/useMessages';

/** What the dialog sends: to whom, and the words. */
export interface NewChatMessage {
  handle: string;
  body: string;
}

/**
 * Follows one send.
 *
 * @returns send (resolves once sent, rejects when refused), whether it is sending, and the reason
 *   a send was refused, with the minutes to wait when too many were sent
 */
export function useStartChat() {
  const queryClient = useQueryClient();
  const sending = useMutation({
    mutationFn: async (message: NewChatMessage) =>
      sendMessage(await requireClient(), message.handle, message.body),
    // The Inbox reads the chats again, so the new one is in the list when the dialog closes.
    onSuccess: async () => queryClient.invalidateQueries({ queryKey: messagesKeys.all }),
  });
  const refusal = messagesFailureOf(sending.error);
  return {
    send: (message: NewChatMessage) => sending.mutateAsync(message),
    isSending: sending.isPending,
    failure: refusal.failure,
    waitMinutes: refusal.waitMinutes,
  };
}
