/**
 * useFirstReading: one chapter shared with this reader before it is published, and what they can
 * do with it (story S1-E3-24): Read, No thanks, Stop reading, send the answers, delete one.
 *
 * Who calls it: the request (FirstReaderRequest) and the reader's page (FirstReadingPage). What it
 * calls: api/firstReading.ts. The Inbox's list reads again after each press, because a row there
 * may change or go.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  answerFirstReaderRequest,
  deleteFirstReaderAnswer,
  fetchFirstReading,
  SendingError,
  sendFirstReaderAnswers,
  stopFirstReading,
  type FirstReading,
} from '../api/firstReading';

/** One press by the reader. */
export type FirstReadingAction =
  | { kind: 'read' }
  | { kind: 'decline' }
  | { kind: 'stop' }
  | { kind: 'send'; copyId: string; answers: string[] }
  | { kind: 'delete'; answerId: string };

/** Sends one action. */
async function send(itemId: string, action: FirstReadingAction): Promise<void> {
  const client = await requireClient();
  if (action.kind === 'read') await answerFirstReaderRequest(client, itemId, true);
  if (action.kind === 'decline') await answerFirstReaderRequest(client, itemId, false);
  if (action.kind === 'stop') await stopFirstReading(client, itemId);
  if (action.kind === 'send') {
    await sendFirstReaderAnswers(client, itemId, action.copyId, action.answers);
  }
  if (action.kind === 'delete') await deleteFirstReaderAnswer(client, action.answerId);
}

/**
 * Follows one shared chapter.
 *
 * @param itemId - the item's id, from the notification or the address
 * @returns item (null when there is none), isKnown, isSignedIn, loadFailed; run(action), which
 *   answers null when it worked, else why not; refresh(), which asks the database again and
 *   answers the item as it is now; isBusy
 */
export function useFirstReading(itemId: string) {
  const { userId, isKnown: isSessionKnown } = useSession();
  const queryClient = useQueryClient();
  const itemKey = ['first-reading', userId, itemId];
  const item = useQuery({
    queryKey: itemKey,
    enabled: userId !== null,
    queryFn: async () => fetchFirstReading(await requireClient(), itemId),
  });

  /** Asks again, for the item and the Inbox's rows. */
  const askAgain = () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: itemKey }),
      queryClient.invalidateQueries({ queryKey: ['notifications'] }),
    ]);
  const action = useMutation({
    mutationFn: (wanted: FirstReadingAction) => send(itemId, wanted),
    onSettled: askAgain,
  });

  return {
    item: item.data ?? null,
    isSignedIn: userId !== null,
    isKnown: isSessionKnown && (userId === null || !item.isPending),
    loadFailed: item.isError,
    run: async (wanted: FirstReadingAction): Promise<SendingError | null> => {
      try {
        await action.mutateAsync(wanted);
        return null;
      } catch (error) {
        return error instanceof SendingError ? error : new SendingError('failed');
      }
    },
    refresh: async (): Promise<FirstReading | null> => {
      await askAgain();
      return queryClient.getQueryData<FirstReading | null>(itemKey) ?? null;
    },
    isBusy: action.isPending,
  };
}

/** What useFirstReading returns, for the page's parts. */
export type FirstReadingState = ReturnType<typeof useFirstReading>;

/**
 * After the report dialog of a request closed: a sent report closes the request, so its screen is
 * left as after No thanks. A dialog closed without a report changes nothing.
 *
 * @param state - the request's item
 * @param leave - goes to where the reader is after No thanks
 */
export async function leaveIfReported(
  state: Pick<FirstReadingState, 'refresh'>,
  leave: () => void,
): Promise<void> {
  const item = await state.refresh();
  if (item?.state !== 'asked') leave();
}
