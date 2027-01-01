/**
 * useTeamMessage: the message from the team that is open in the Inbox, and deleting it (story
 * S1-E10-41).
 *
 * Who calls it: TeamMessagePanel. What it calls: api/teamMessage.ts. After a delete the Inbox's list
 * reads again, because the row goes with the message.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { deleteTeamMessage, fetchTeamMessage } from '../api/teamMessage';

/**
 * Follows one message.
 *
 * @param notificationId - the notification it came with
 * @returns message (null when it is gone), isLoading, loadFailed; remove(), which answers true once
 *   the message is deleted; isRemoving and removeFailed
 */
export function useTeamMessage(notificationId: string) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const messageKey = ['team-message', userId, notificationId];
  const message = useQuery({
    queryKey: messageKey,
    enabled: userId !== null,
    queryFn: async () => fetchTeamMessage(await requireClient(), notificationId),
  });
  const removal = useMutation({
    mutationFn: async () => deleteTeamMessage(await requireClient(), notificationId),
    onSuccess: async () => {
      // Step 1: the words leave this tab's memory too.
      queryClient.removeQueries({ queryKey: messageKey });
      // Step 2: the row goes from the list.
      await queryClient.invalidateQueries({ queryKey: ['notifications'] });
    },
  });
  return {
    message: message.data ?? null,
    isLoading: message.isPending,
    loadFailed: message.isError,
    remove: async (): Promise<boolean> => {
      try {
        await removal.mutateAsync();
        return true;
      } catch {
        // Shown from removeFailed, beside the button.
        return false;
      }
    },
    isRemoving: removal.isPending,
    removeFailed: removal.isError,
  };
}
