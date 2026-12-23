/**
 * The hooks behind Delete now (story S1-E13-16).
 *
 * Who calls them: DeleteAccountDialog and DeletionEffectsList. What they call:
 * api/deleteAccountNow.ts, lib/justDeleted.ts and features/auth to forget the sign-in here.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useNavigate } from 'react-router';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { signOutHere } from '@/features/auth/api/signIn';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  deleteAccountNow,
  fetchDeletionEffects,
  type DeleteNowOutcome,
  type DeletionEffects,
} from '../api/deleteAccountNow';
import { rememberJustDeleted } from '../lib/justDeleted';

import { accountDeletionKey } from './useAccountDeletion';

/** The page that says the account is deleted (board J18c). */
const accountDeletedPath = '/account-deleted';

/**
 * "Delete now": deletes the account, opens Account deleted and forgets the sign-in on this device.
 *
 * @returns TanStack Query's mutation, called with the username; its data is the outcome
 */
export function useDeleteAccountNow() {
  const queryClient = useQueryClient();
  const navigate = useNavigate();
  const { userId } = useSession();
  return useMutation<DeleteNowOutcome, Error, string>({
    mutationFn: async (handle) => {
      const client = await requireClient();
      const result = await deleteAccountNow(client);
      if (result.outcome !== 'deleted') return result;
      // Step 1: the page first, so nothing is drawn for a signed-out visitor in between.
      rememberJustDeleted({ handle, emailSent: result.emailSent });
      await navigate(accountDeletedPath, { replace: true });
      // Step 2: the database ended every session already; this device forgets its own copy.
      await signOutHere(client).catch(() => undefined);
      queryClient.clear();
      return result;
    },
    onSuccess: (result) => {
      // An old log-in brings back the ways to log in again.
      if (result.outcome === 'sign_in_again') {
        void queryClient.invalidateQueries({ queryKey: accountDeletionKey(userId) });
      }
    },
  });
}

/**
 * What other people lose with the account, read when the dialog opens.
 *
 * @param isEnabled - false while Delete now is off: the database part of it is not asked then
 * @returns TanStack Query's result
 */
export function useDeletionEffects(isEnabled: boolean) {
  const { userId } = useSession();
  return useQuery<DeletionEffects>({
    queryKey: ['account-deletion-effects', userId],
    enabled: isEnabled && userId !== null,
    staleTime: 0,
    queryFn: async () => fetchDeletionEffects(await requireClient()),
  });
}
