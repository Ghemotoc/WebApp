/**
 * useMyFinishAccount: what the signed-in member still owes before posting, and the page's writes
 * (DOB-1b, board H17).
 *
 * Who calls it: FinishAccountPage and FinishAccountNotice.
 * What it calls: api/finishAccount.ts. It reads nothing while signed out or while the
 * date_of_birth_rules flag is off (the switch-over turns it on), so it costs no request before.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import {
  fetchMyFinishAccount,
  finishAccountQueryKey,
  resendConfirmationEmail,
  saveMyBirthDate,
  type FinishAccount,
} from '../api/finishAccount';

/**
 * Whether anything is still owed.
 *
 * @param finish - the answer, or null/undefined
 * @returns true when the date of birth or the email confirmation is owed
 */
export function isFinishOwed(finish: FinishAccount | null | undefined): boolean {
  return finish?.needsBirthDate === true || finish?.needsEmail === true;
}

/**
 * Follows what is owed and offers the two writes.
 *
 * @returns finish (undefined while loading, null when nothing is read), loadFailed, saveDate,
 *   resend and the signed-in userId
 */
export function useMyFinishAccount() {
  const { userId } = useSession();
  const flags = useFeatureFlags();
  const queryClient = useQueryClient();
  const queryKey = finishAccountQueryKey(userId);
  const isOn = userId !== null && flags.isOn('date_of_birth_rules', false);
  const query = useQuery<FinishAccount | null>({
    queryKey,
    enabled: isOn,
    queryFn: async () => fetchMyFinishAccount(await requireClient()),
  });
  // After a save the account's state changes, so every account read is fetched again.
  const saveDate = useMutation({
    mutationFn: async (isoDate: string) => saveMyBirthDate(await requireClient(), isoDate),
    onSuccess: () => queryClient.invalidateQueries(),
  });
  const resend = useMutation({
    mutationFn: async (email: string) => resendConfirmationEmail(await requireClient(), email),
    onSuccess: () => queryClient.invalidateQueries({ queryKey }),
  });
  return {
    finish: isOn ? query.data : null,
    loadFailed: query.isError,
    saveDate,
    resend,
    userId,
  };
}
