/**
 * useFirstReaders: the writer's First readers page and its actions (story S1-E3-24).
 *
 * Who calls it: FirstReadersPage. What it calls: api/firstReaders.ts. Every action reads the page
 * again, also after a refusal: the refusal may mean that the list on the screen is out of date.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  addFirstReader,
  fetchFirstReadersPage,
  findFirstReader,
  FirstReadersError,
  removeFirstReader,
  shareWithFirstReaders,
  stopFirstReaders,
} from '../api/firstReaders';

/** One press on the page. */
export type FirstReadersAction =
  | { kind: 'share'; handles: string[]; questions: string[] }
  | { kind: 'add'; handle: string }
  | { kind: 'remove'; readerRowId: string }
  | { kind: 'stop' };

/** Sends one action. */
async function send(chapterCode: string, action: FirstReadersAction): Promise<void> {
  const client = await requireClient();
  switch (action.kind) {
    case 'share':
      return shareWithFirstReaders(client, chapterCode, action.handles, action.questions);
    case 'add':
      return addFirstReader(client, chapterCode, action.handle);
    case 'remove':
      return removeFirstReader(client, action.readerRowId);
    case 'stop':
      return stopFirstReaders(client, chapterCode);
  }
}

/**
 * Follows the page of one chapter.
 *
 * @param chapterCode - the draft chapter's code
 * @returns page (null when there is none), isKnown, isSignedIn, loadFailed; run(action), which
 *   answers why it was refused; findPerson(username), null when they can't be added; isBusy
 */
export function useFirstReaders(chapterCode: string) {
  const { userId, isKnown: isSessionKnown } = useSession();
  const queryClient = useQueryClient();
  const pageKey = ['first-readers-page', userId, chapterCode];
  const page = useQuery({
    queryKey: pageKey,
    enabled: userId !== null,
    queryFn: async () => fetchFirstReadersPage(await requireClient(), chapterCode),
  });
  const action = useMutation({
    mutationFn: (wanted: FirstReadersAction) => send(chapterCode, wanted),
    onSettled: () => queryClient.invalidateQueries({ queryKey: pageKey }),
  });

  return {
    page: page.data ?? null,
    isSignedIn: userId !== null,
    isKnown: isSessionKnown && (userId === null || !page.isPending),
    loadFailed: page.isError,
    /** Runs an action; answers null when it worked, else why it was refused. */
    run: async (wanted: FirstReadersAction): Promise<FirstReadersError | null> => {
      try {
        await action.mutateAsync(wanted);
        return null;
      } catch (error) {
        return asFirstReadersError(error);
      }
    },
    findPerson: async (handle: string) =>
      findFirstReader(await requireClient(), chapterCode, handle),
    isBusy: action.isPending,
  };
}

/** What useFirstReaders returns, for the page's parts. */
export type FirstReadersState = ReturnType<typeof useFirstReaders>;

/** Any error (a refusal, or a lost connection) as one the page has words for. */
export function asFirstReadersError(error: unknown): FirstReadersError {
  return error instanceof FirstReadersError ? error : new FirstReadersError('failed');
}
